import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct AppleSignInTests {
    private nonisolated static let issued = #"{"token":"bwk_apple","keyId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a11","name":"iPhone: Test"}"#
    private nonisolated static let profileJSON = #"{"id":"00000000-0000-0000-0000-00000000b10c","name":"A","accountName":"A","customDisplayName":null,"role":"User","memberSince":"2025-01-01T00:00:00+00:00","avatarUrl":null,"homeWallId":null,"gradeScale":"font","notifications":{},"appleLinked":false}"#
    private nonisolated static let account = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":null,"avatarUrl":null,"keyName":"iPhone: Test"}"#

    private func makeStore(
        apple: FakeAppleAuthorizer = FakeAppleAuthorizer(), credentials: InMemoryCredentialStore = InMemoryCredentialStore(),
        handler: @escaping StubURLProtocol.Handler
    ) -> (AuthStore, InMemoryCredentialStore, FakeAppleAuthorizer, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let auth = AuthStore(
            credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "x"), appleAuthorizer: apple, session: session)
        return (auth, credentials, apple, base)
    }

    private nonisolated static func happy(_ request: URLRequest) -> (Int, Data) {
        switch request.url?.path() {
        case "/api/device-link/apple/nonce": (200, Data(#"{"nonce":"server-nonce-1"}"#.utf8))
        case "/api/device-link/apple": (200, Data(issued.utf8))
        default: (200, Data(account.utf8))
        }
    }

    @Test func theNonceIsHashedAsLowercaseHexSha256() {
        #expect(AppleNonce.hashed("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(AppleNonce.hashed("") == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
    }

    @Test func signsInWithAppleAndStoresTheKey() async throws {
        let (auth, credentials, apple, base) = makeStore(handler: Self.happy)
        await auth.load(instance: base)
        await auth.signInWithApple()

        #expect(try credentials.key(for: base) == "bwk_apple")
        guard case .signedIn(let account) = auth.state else {
            Issue.record("not signed in: \(auth.state)")
            return
        }
        #expect(account?.displayName == "Alex")
        #expect(apple.hashedNonces == [AppleNonce.hashed("server-nonce-1")])
        let sent = StubURLProtocol.recorded(for: base).first { $0.url?.path() == "/api/device-link/apple" }
        let sentBody = try #require(sent?.httpBody)
        let body = try #require(try JSONSerialization.jsonObject(with: sentBody) as? [String: Any])
        #expect(body["identityToken"] as? String == "apple.identity.token")
        #expect(body["nonce"] as? String == "server-nonce-1")
        #expect(body["device"] as? String == DeviceName.current)
        #expect(sent?.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test func aNotLinkedAnswerShowsTheInstancesSentence() async throws {
        let (auth, credentials, _, base) = makeStore { request in
            request.url?.path() == "/api/device-link/apple"
                ? (404, Data(#"{"message":"No Blocwerk account is linked to this Apple ID. Sign in the other way and link it in your profile."}"#.utf8))
                : Self.happy(request)
        }
        await auth.load(instance: base)
        await auth.signInWithApple()
        #expect(auth.state == .signedOut)
        #expect(auth.notice == "No Blocwerk account is linked to this Apple ID. Sign in the other way and link it in your profile.")
        #expect(try credentials.key(for: base) == nil)
    }

    @Test func eachRefusalHasItsSentence() async throws {
        func notice(for status: Int, _ body: String) async -> String? {
            let (auth, _, _, base) = makeStore { request in
                request.url?.path() == "/api/device-link/apple" ? (status, Data(body.utf8)) : Self.happy(request)
            }
            await auth.load(instance: base)
            await auth.signInWithApple()
            return auth.notice
        }
        #expect(await notice(for: 400, #"{"error":"invalid_grant"}"#) == "Apple could not confirm this sign-in. Try again.")
        #expect(await notice(for: 429, "{}") == "Too many attempts. Try again in a moment.")
        #expect(await notice(for: 500, "") == "The instance could not use Sign in with Apple. Try again later.")
    }

    @Test func closingAppleSheetSaysNothing() async {
        let apple = FakeAppleAuthorizer()
        apple.answer = .failure(.cancelled)
        let (auth, _, _, base) = makeStore(apple: apple, handler: Self.happy)
        await auth.load(instance: base)
        await auth.signInWithApple()
        #expect(auth.state == .signedOut)
        #expect(auth.notice == nil)
    }

    @Test func aFailedSheetSaysSo() async {
        let apple = FakeAppleAuthorizer()
        apple.answer = .failure(.authorizationFailed)
        let (auth, _, _, base) = makeStore(apple: apple, handler: Self.happy)
        await auth.load(instance: base)
        await auth.signInWithApple()
        #expect(auth.notice == "Sign in with Apple did not finish. Try again.")
    }

    @Test func anUnreachableInstanceSaysSo() async {
        let (auth, _, _, base) = makeStore { _ in (500, Data()) }
        await auth.load(instance: base)
        await auth.signInWithApple()
        #expect(auth.state == .signedOut)
        #expect(auth.notice == "The instance could not use Sign in with Apple. Try again later.")
    }

    @Test func faceIDReplacesAMissingKeyAtLaunchOnce() async throws {
        let (auth, credentials, apple, base) = makeStore(handler: Self.happy)
        auth.automaticAppleSignIn = true
        await auth.load(instance: base)
        #expect(try credentials.key(for: base) == "bwk_apple")
        #expect(auth.state.isSignedIn)
        #expect(apple.hashedNonces.count == 1)
    }

    @Test func withoutFaceIDAMissingKeyStaysSignedOut() async {
        let (auth, _, apple, base) = makeStore(handler: Self.happy)
        await auth.load(instance: base)
        #expect(auth.state == .signedOut)
        #expect(apple.hashedNonces.isEmpty)
    }

    @Test func aFailedAutomaticRunIsNotRepeated() async {
        let apple = FakeAppleAuthorizer()
        apple.answer = .failure(.authorizationFailed)
        let (auth, _, _, base) = makeStore(apple: apple, handler: Self.happy)
        auth.automaticAppleSignIn = true
        await auth.load(instance: base)
        await auth.load(instance: base)
        #expect(apple.hashedNonces.count == 1)
        #expect(auth.notice == nil || auth.state == .signedOut)
    }

    @Test func aRejectedKeyIsReplacedWhenFaceIDIsOn() async throws {
        let credentials = InMemoryCredentialStore()
        let (session, base) = StubURLProtocol.session { request in
            if request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_old" {
                return (401, Data())
            }
            return Self.happy(request)
        }
        try credentials.save("bwk_old", for: base)
        let apple = FakeAppleAuthorizer()
        let auth = AuthStore(
            credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "x"), appleAuthorizer: apple, session: session)
        auth.automaticAppleSignIn = true
        await auth.load(instance: base)
        // The account check with the old key answered 401: the key is forgotten and Apple signs in again.
        for _ in 0..<50 where try credentials.key(for: base) != "bwk_apple" {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(try credentials.key(for: base) == "bwk_apple")
        #expect(apple.hashedNonces.count == 1)
    }

    @Test func anotherInstanceBecomingActiveDropsTheAnswer() async throws {
        let apple = FakeAppleAuthorizer()
        let (auth, credentials, _, base) = makeStore(apple: apple, handler: Self.happy)
        await auth.load(instance: base)
        let other = try #require(URL(string: "https://other.test"))
        let sign = Task { await auth.signInWithApple() }
        await auth.load(instance: other)
        await sign.value
        #expect(try credentials.key(for: base) == nil || auth.instance == other)
    }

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
            case "/api/v1/me/profile": (200, Data(Self.profileJSON.utf8))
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
        let (auth, _, apple, base) = makeStore { request in
            if request.url?.path() == "/api/device-link/apple/nonce" {
                let n = counter.withLock { value -> Int in value += 1; return value }
                return (200, Data(#"{"nonce":"nonce-\#(n)"}"#.utf8))
            }
            return request.url?.path() == "/api/device-link/apple"
                ? (404, Data(#"{"message":"No account is linked."}"#.utf8)) : Self.happy(request)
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
        let (auth, _, _, base) = makeStore { request in
            request.url?.path() == "/api/device-link/token" ? (200, Data(Self.issued.utf8)) : Self.happy(request)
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
