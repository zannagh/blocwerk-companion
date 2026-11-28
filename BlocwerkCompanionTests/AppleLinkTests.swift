import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct AppleLinkTests {
    // MARK: Linking

    @Test func linksAndUnlinksThroughTheDeviceRoutes() async throws {
        let (session, base) = StubURLProtocol.session { request in
            switch (request.httpMethod, request.url?.path()) {
            case ("POST", "/api/device-link/apple/nonce"): (200, Data(#"{"nonce":"n-1"}"#.utf8))
            case ("POST", "/api/v1/me/apple"), ("DELETE", "/api/v1/me/apple"): (204, Data())
            default: (404, Data())
            }
        }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)
        let service = APIProfileService(client: client)
        let apple = FakeAppleAuthorizer()
        let nonce = try await service.appleNonce()
        let token = try await apple.identityToken(hashedNonce: AppleNonce.hashed(nonce))
        try await service.linkApple(identityToken: token, nonce: nonce)
        try await service.unlinkApple()
        let requests = StubURLProtocol.recorded(for: base)
        let link = try #require(requests.first { $0.url?.path() == "/api/v1/me/apple" && $0.httpMethod == "POST" })
        #expect(link.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_k")
        let linkBody = try #require(link.httpBody)
        let body = try #require(try JSONSerialization.jsonObject(with: linkBody) as? [String: Any])
        #expect(body["identityToken"] as? String == "apple.identity.token")
        #expect(body["nonce"] as? String == "n-1")
        #expect(requests.last?.httpMethod == "DELETE")
    }

    @Test func aRefusedLinkShowsTheInstancesSentence() async throws {
        let (session, base) = StubURLProtocol.session { request in
            switch request.url?.path() {
            case "/api/device-link/apple/nonce": (200, Data(#"{"nonce":"n"}"#.utf8))
            case "/api/v1/me/apple": (409, Data(#"{"message":"This Apple ID is linked to another account."}"#.utf8))
            case "/api/v1/me/profile": (200, Data(AppleSignInFixtures.profileJSON.utf8))
            default: (200, Data("[]".utf8))
            }
        }
        let service = APIProfileService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "k"), session: session))
        let model = ProfileViewModel(service: service)
        // A profile has to be loaded for the model to act.
        await model.load()
        await model.linkApple(using: FakeAppleAuthorizer())
        #expect(model.errors[.apple] == "This Apple ID is linked to another account.")
    }

    @Test func linkingFlipsTheFlagFromTheReloadedProfile() async {
        let model = ProfileViewModel(service: FixtureProfileService())
        await model.load()
        #expect(model.profile?.appleLinked == false)
        await model.linkApple(using: FakeAppleAuthorizer())
        #expect(model.profile?.appleLinked == true)
        await model.unlinkApple()
        #expect(model.profile?.appleLinked == false)
        #expect(model.errors[.apple] == nil)
    }

    @Test func closingAppleSheetWhileLinkingChangesNothing() async {
        let model = ProfileViewModel(service: FixtureProfileService())
        await model.load()
        let apple = FakeAppleAuthorizer()
        apple.answer = .failure(.cancelled)
        await model.linkApple(using: apple)
        #expect(model.profile?.appleLinked == false)
        #expect(model.errors[.apple] == nil)
    }

    @Test func everyAttemptFetchesAFreshNonce() async throws {
        let counter = Mutex(0)
        let (auth, _, apple, base) = AppleSignInFixtures.makeStore { request in
            if request.url?.path() == "/api/device-link/apple/nonce" {
                let n = counter.withLock { value -> Int in value += 1; return value }
                return (200, Data(#"{"nonce":"nonce-\#(n)"}"#.utf8))
            }
            return request.url?.path() == "/api/device-link/apple"
                ? (404, Data(#"{"message":"No account is linked."}"#.utf8)) : AppleSignInFixtures.happy(request)
        }
        await auth.load(instance: base)
        await auth.signInWithApple()
        await auth.signInWithApple()
        #expect(apple.hashedNonces == [AppleNonce.hashed("nonce-1"), AppleNonce.hashed("nonce-2")])
    }

    @Test func linkingFetchesAFreshNonceEachTime() async throws {
        let counter = Mutex(0)
        let (session, base) = StubURLProtocol.session { request in
            switch request.url?.path() {
            case "/api/device-link/apple/nonce":
                let n = counter.withLock { value -> Int in value += 1; return value }
                return (200, Data(#"{"nonce":"n-\#(n)"}"#.utf8))
            case "/api/v1/me/apple": return (403, Data(#"{"message":"Sign in again on this iPhone to link."}"#.utf8))
            default: return (404, Data())
            }
        }
        let service = APIProfileService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "k"), session: session))
        let apple = FakeAppleAuthorizer()
        for _ in 0..<2 {
            do {
                try await AppleLinker.link(service: service, authorizer: apple)
                Issue.record("linked")
            } catch let error as AppleSignInError {
                #expect(error == .refused("Sign in again on this iPhone to link."))
            }
        }
        #expect(apple.hashedNonces == [AppleNonce.hashed("n-1"), AppleNonce.hashed("n-2")])
    }

    @Test func aWebSignInOffersLinkingButSignInWithAppleDoesNot() async throws {
        let (auth, _, _, base) = AppleSignInFixtures.makeStore { request in
            request.url?.path() == "/api/device-link/token" ? (200, Data(AppleSignInFixtures.issued.utf8)) : AppleSignInFixtures.happy(request)
        }
        await auth.load(instance: base)
        await auth.signInWithApple()
        #expect(auth.state.isSignedIn)
        #expect(!auth.offersAppleLink)
        await auth.signOut()
        auth.prepareSignIn()
        await auth.signIn()
        #expect(auth.offersAppleLink)
    }

    @Test func theOfferIsMadeOnlyWhereNoAppleIDIsLinked() throws {
        func profile(_ linked: String) throws -> MeProfile {
            let json = #"{"id":"00000000-0000-0000-0000-00000000b10c","name":"A","accountName":"A","customDisplayName":null,"role":"User","memberSince":"2025-01-01T00:00:00+00:00","avatarUrl":null,"homeWallId":null,"gradeScale":"font","notifications":{}\#(linked)}"#
            return try DocumentDecoder.decode(MeProfile.self, from: Data(json.utf8))
        }
        #expect(AppleLinkOffer.shouldOffer(try profile(#","appleLinked":false"#)))
        #expect(!AppleLinkOffer.shouldOffer(try profile(#","appleLinked":true"#)))
        #expect(!AppleLinkOffer.shouldOffer(try profile("")))
    }

    @Test func aRefusedLinkKeepsTheInstancesSentenceFor403And409() {
        func refusal(_ status: Int) -> AppleSignInError {
            let response = HTTPURLResponse(url: URL(string: "https://x.test")!, statusCode: status, httpVersion: nil, headerFields: nil)!
            return APIClient.refusal(response, Data(#"{"message":"Sign in again on this iPhone to link."}"#.utf8))
        }
        #expect(refusal(403) == .refused("Sign in again on this iPhone to link."))
        #expect(refusal(409) == .refused("Sign in again on this iPhone to link."))
        #expect(refusal(400) == .refused("Sign in again on this iPhone to link."))
    }

    @Test func theProfileDecodesTheFlagAndOlderInstancesLeaveItOut() throws {
        func decode(_ extra: String) throws -> MeProfile {
            let json = #"{"id":"00000000-0000-0000-0000-00000000b10c","name":"A","accountName":"A","customDisplayName":null,"role":"User","memberSince":"2025-01-01T00:00:00+00:00","avatarUrl":null,"homeWallId":null,"gradeScale":"font","notifications":{}\#(extra)}"#
            return try DocumentDecoder.decode(MeProfile.self, from: Data(json.utf8))
        }
        #expect(try decode(#","appleLinked":true"#).appleLinked == true)
        #expect(try decode("").appleLinked == nil)
    }
}
