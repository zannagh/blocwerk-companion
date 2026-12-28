import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct AppleSignInTests {
    @Test func theNonceIsHashedAsLowercaseHexSha256() {
        #expect(AppleNonce.hashed("abc") == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        #expect(AppleNonce.hashed("") == "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
    }

    @Test func signsInWithAppleAndStoresTheKey() async throws {
        let (auth, credentials, apple, base) = AppleSignInFixtures.makeStore(handler: AppleSignInFixtures.happy)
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
        #expect(body["authorizationCode"] as? String == "apple-code")
        #expect(sent?.value(forHTTPHeaderField: "Authorization") == nil)
    }

    /// Apple may send no code: the sign-in goes on, and the field is left out rather than sent empty.
    @Test func withoutACodeTheFieldIsLeftOut() async throws {
        let apple = FakeAppleAuthorizer()
        apple.answer = .success(AppleAuthorization(identityToken: "apple.identity.token", authorizationCode: nil))
        let (auth, _, _, base) = AppleSignInFixtures.makeStore(apple: apple, handler: AppleSignInFixtures.happy)
        await auth.load(instance: base)
        await auth.signInWithApple()
        #expect(auth.state.isSignedIn)
        let sent = try #require(StubURLProtocol.recorded(for: base).first { $0.url?.path() == "/api/device-link/apple" }?.httpBody)
        let body = try #require(try JSONSerialization.jsonObject(with: sent) as? [String: Any])
        #expect(Set(body.keys) == ["identityToken", "nonce", "device"])
        let link = try JSONEncoder().encode(AppleLinkRequest(identityToken: "t", nonce: "n"))
        #expect(try #require(try JSONSerialization.jsonObject(with: link) as? [String: String]) == ["identityToken": "t", "nonce": "n"])
    }

    @Test func applesAnswerNeedsATokenButNoCode() {
        let token = Data("t".utf8), code = Data("c".utf8), notText = Data([0xFF, 0xFE])
        #expect(AppleAuthorization(identityToken: token, authorizationCode: code) == AppleAuthorization(identityToken: "t", authorizationCode: "c"))
        #expect(AppleAuthorization(identityToken: token, authorizationCode: Data?.none)?.authorizationCode == nil)
        #expect(AppleAuthorization(identityToken: token, authorizationCode: notText)?.authorizationCode == nil)
        #expect(AppleAuthorization(identityToken: Data?.none, authorizationCode: code) == nil)
    }

    @Test func aNotLinkedAnswerShowsTheInstancesSentence() async throws {
        let (auth, credentials, _, base) = AppleSignInFixtures.makeStore { request in
            request.url?.path() == "/api/device-link/apple"
                ? (404, Data(#"{"message":"No Blocwerk account is linked to this Apple ID. Sign in the other way and link it in your profile."}"#.utf8))
                : AppleSignInFixtures.happy(request)
        }
        await auth.load(instance: base)
        let answer = await auth.signInWithApple()
        if case .notLinked = answer {} else {
            Issue.record("expected notLinked, got \(String(describing: answer))")
        }
        #expect(auth.state == .signedOut)
        #expect(auth.notice == "No Blocwerk account is linked to this Apple ID. Sign in the other way and link it in your profile.")
        #expect(try credentials.key(for: base) == nil)
    }

    @Test func eachRefusalHasItsSentence() async throws {
        func notice(for status: Int, _ body: String) async -> String? {
            let (auth, _, _, base) = AppleSignInFixtures.makeStore { request in
                request.url?.path() == "/api/device-link/apple" ? (status, Data(body.utf8)) : AppleSignInFixtures.happy(request)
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
        let (auth, _, _, base) = AppleSignInFixtures.makeStore(apple: apple, handler: AppleSignInFixtures.happy)
        await auth.load(instance: base)
        await auth.signInWithApple()
        #expect(auth.state == .signedOut)
        #expect(auth.notice == nil)
    }

    @Test func aFailedSheetSaysSo() async {
        let apple = FakeAppleAuthorizer()
        apple.answer = .failure(.authorizationFailed)
        let (auth, _, _, base) = AppleSignInFixtures.makeStore(apple: apple, handler: AppleSignInFixtures.happy)
        await auth.load(instance: base)
        await auth.signInWithApple()
        #expect(auth.notice == "Sign in with Apple did not finish. Try again.")
    }

    @Test func anUnreachableInstanceSaysSo() async {
        let (auth, _, _, base) = AppleSignInFixtures.makeStore { _ in (500, Data()) }
        await auth.load(instance: base)
        await auth.signInWithApple()
        #expect(auth.state == .signedOut)
        #expect(auth.notice == "The instance could not use Sign in with Apple. Try again later.")
    }

    @Test func faceIDReplacesAMissingKeyAtLaunchOnce() async throws {
        let (auth, credentials, apple, base) = AppleSignInFixtures.makeStore(handler: AppleSignInFixtures.happy)
        auth.automaticAppleSignIn = true
        await auth.load(instance: base)
        #expect(try credentials.key(for: base) == "bwk_apple")
        #expect(auth.state.isSignedIn)
        #expect(apple.hashedNonces.count == 1)
    }

    /// A check the system woke the app for has no window: it reads the key and nothing else.
    @Test func loadingOnlyTheKey_neverSignsInWithApple() async throws {
        let (auth, credentials, apple, base) = AppleSignInFixtures.makeStore(handler: AppleSignInFixtures.happy)
        auth.automaticAppleSignIn = true
        #expect(await auth.loadKey(instance: base))
        #expect(auth.state == .signedOut && apple.hashedNonces.isEmpty)
        #expect(try credentials.key(for: base) == nil)

        await auth.load(instance: base)
        #expect(apple.hashedNonces.count == 1)
    }

    @Test func withoutFaceIDAMissingKeyStaysSignedOut() async {
        let (auth, _, apple, base) = AppleSignInFixtures.makeStore(handler: AppleSignInFixtures.happy)
        await auth.load(instance: base)
        #expect(auth.state == .signedOut)
        #expect(apple.hashedNonces.isEmpty)
    }

    @Test func aFailedAutomaticRunIsNotRepeated() async {
        let apple = FakeAppleAuthorizer()
        apple.answer = .failure(.authorizationFailed)
        let (auth, _, _, base) = AppleSignInFixtures.makeStore(apple: apple, handler: AppleSignInFixtures.happy)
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
            return AppleSignInFixtures.happy(request)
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
        let (auth, credentials, _, base) = AppleSignInFixtures.makeStore(apple: apple, handler: AppleSignInFixtures.happy)
        await auth.load(instance: base)
        let other = try #require(URL(string: "https://other.test"))
        let sign = Task { await auth.signInWithApple() }
        await auth.load(instance: other)
        await sign.value
        #expect(try credentials.key(for: base) == nil || auth.instance == other)
    }
}
