import Foundation
import Testing
@testable import Blocwerk

/// "Sign in with username" against a stubbed instance: the key on success, the code step, and each refusal's sentence.
@MainActor
struct PasswordSignInTests {
    nonisolated static let route = "/api/device-link/password"
    nonisolated static let issued = #"{"token":"bwk_password","keyId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a12","name":"iPhone: Test"}"#

    /// A store on a stubbed instance that answers the password route with `answer` and everything else as signed in.
    static func makeStore(
        _ answer: @escaping @Sendable (URLRequest) -> (Int, Data)
    ) async -> (AuthStore, InMemoryCredentialStore, URL) {
        let (auth, credentials, _, base) = AppleSignInFixtures.makeStore { request in
            request.url?.path() == route ? answer(request) : AppleSignInFixtures.happy(request)
        }
        await auth.load(instance: base)
        return (auth, credentials, base)
    }

    static func sentBodies(_ base: URL) throws -> [[String: Any]] {
        try StubURLProtocol.recorded(for: base)
            .filter { $0.url?.path() == route }
            .map { request in
                let data = try #require(request.httpBody)
                return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
            }
    }

    @Test func signsInStoresTheKeyAndOffersTheAppleLink() async throws {
        let (auth, credentials, base) = await Self.makeStore { _ in (200, Data(Self.issued.utf8)) }
        let model = PasswordSignInModel(login: "  Blocwerk-Tester ")
        model.password = "secret-1"

        await model.submit(with: auth)

        #expect(model.finished)
        #expect(model.password.isEmpty)
        #expect(try credentials.key(for: base) == "bwk_password")
        #expect(auth.state.isSignedIn)
        #expect(auth.offersAppleLink)
        let sent = try #require(StubURLProtocol.recorded(for: base).first { $0.url?.path() == Self.route })
        #expect(sent.httpMethod == "POST")
        #expect(sent.value(forHTTPHeaderField: "Authorization") == nil)
        let body = try #require(try Self.sentBodies(base).first)
        #expect(body["login"] as? String == "Blocwerk-Tester")
        #expect(body["password"] as? String == "secret-1")
        #expect(body["device"] as? String == DeviceName.current)
        #expect(body["totpCode"] == nil || body["totpCode"] is NSNull)
    }

    @Test func aRequiredCodeOpensTheCodeStep_ThenSignsInWithIt() async throws {
        let (auth, credentials, base) = await Self.makeStore { request in
            let body = (try? JSONSerialization.jsonObject(with: request.httpBody ?? Data())) as? [String: Any]
            return body?["totpCode"] as? String == "123456"
                ? (200, Data(Self.issued.utf8))
                : (400, Data(#"{"error":"totp_required"}"#.utf8))
        }
        let model = PasswordSignInModel(login: "anna")
        model.password = "secret-1"

        await model.submit(with: auth)
        #expect(model.step == .code)
        #expect(model.message == nil)
        #expect(!model.canSubmit)
        #expect(try credentials.key(for: base) == nil)

        model.code = "123 456"
        await model.submit(with: auth)

        #expect(model.finished)
        #expect(try credentials.key(for: base) == "bwk_password")
        let bodies = try Self.sentBodies(base)
        #expect(bodies.count == 2)
        #expect(bodies.last?["password"] as? String == "secret-1")
        #expect(bodies.last?["totpCode"] as? String == "123456")
    }

    @Test func aWrongCodeStaysOnTheCodeStepWithItsSentence() async {
        let (auth, _, _) = await Self.makeStore { _ in (400, Data(#"{"error":"invalid_totp"}"#.utf8)) }
        let model = PasswordSignInModel(login: "anna", step: .code)
        model.password = "secret-1"
        model.code = "654321"

        await model.submit(with: auth)

        #expect(model.step == .code)
        #expect(model.code.isEmpty)
        #expect(model.message == "That code did not work. Enter the code your authenticator app shows now.")
        #expect(!auth.state.isSignedIn)
    }

    @Test func aRefusalDuringTheCodeStepStartsOver() async {
        let (auth, _, _) = await Self.makeStore { _ in (400, Data(#"{"error":"invalid_grant"}"#.utf8)) }
        let model = PasswordSignInModel(login: "anna", step: .code)
        model.password = "secret-1"
        model.code = "654321"

        await model.submit(with: auth)

        #expect(model.step == .credentials)
        #expect(model.password.isEmpty)
        #expect(model.login == "anna")
        #expect(model.message == PasswordSignInError.invalidGrant.message)
    }

    @Test func eachRefusalHasAPlainSentence() async {
        func message(_ status: Int, _ body: String) async -> String? {
            let (auth, _, _) = await Self.makeStore { _ in (status, Data(body.utf8)) }
            let model = PasswordSignInModel(login: "anna")
            model.password = "secret-1"
            await model.submit(with: auth)
            #expect(!model.finished)
            return model.message
        }
        #expect(await message(400, #"{"error":"invalid_grant"}"#)
            == "The username or password is not right. After 5 wrong tries, signing in is paused for 15 minutes.")
        #expect(await message(429, "") == "Too many attempts. Wait a few minutes, then try again.")
        #expect(await message(404, "")
            == "This instance does not offer signing in with a username. Use Sign in or Sign in with Apple.")
        #expect(await message(403, #"{"message":"A kiosk tablet cannot sign in a device."}"#) == "A kiosk tablet cannot sign in a device.")
        #expect(await message(400, #"{"error":"invalid_request"}"#) == "Enter your username or e-mail and your password.")
        #expect(await message(500, "") == "The instance could not sign you in. Try again later.")
    }

    @Test func aKeyThatCannotBeStoredSaysSo() async throws {
        let credentials = RecordingCredentialStore()
        credentials.failOnSave = true
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path() == Self.route ? (200, Data(Self.issued.utf8)) : AppleSignInFixtures.happy(request)
        }
        let auth = AuthStore(
            credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "x"),
            appleAuthorizer: FakeAppleAuthorizer(), session: session)
        await auth.load(instance: base)
        let model = PasswordSignInModel(login: "anna")
        model.password = "secret-1"

        await model.submit(with: auth)

        #expect(model.message == "The key could not be stored on this iPhone.")
        #expect(auth.state == .signedOut)
    }

    @Test func theKeyBelongsToTheActiveInstanceOnly() async throws {
        let (auth, credentials, base) = await Self.makeStore { _ in (200, Data(Self.issued.utf8)) }
        let other = try #require(URL(string: "https://other.test"))

        try await auth.signInWithPassword(login: "anna", password: "secret-1", totpCode: nil)

        #expect(try credentials.key(for: base) == "bwk_password")
        #expect(try credentials.key(for: other) == nil)
        #expect(StubURLProtocol.recorded(for: base).contains { $0.url?.path() == Self.route })
    }

    @Test func aSignedInStoreDoesNotSignInAgain() async throws {
        let (auth, _, base) = await Self.makeStore { _ in (200, Data(Self.issued.utf8)) }
        try await auth.signInWithPassword(login: "anna", password: "secret-1", totpCode: nil)

        await #expect(throws: PasswordSignInError.instanceChanged) {
            try await auth.signInWithPassword(login: "anna", password: "secret-1", totpCode: nil)
        }
        #expect(try Self.sentBodies(base).count == 1)
    }

    @Test func submitNeedsALoginAPasswordAndASixDigitCode() {
        let model = PasswordSignInModel()
        #expect(!model.canSubmit)
        model.login = " "
        model.password = "x"
        #expect(!model.canSubmit)
        model.login = "anna"
        #expect(model.canSubmit)
        let code = PasswordSignInModel(login: "anna", step: .code)
        code.password = "x"
        code.code = "12345"
        #expect(!code.canSubmit)
        code.code = "123456"
        #expect(code.canSubmit)
        code.back()
        #expect(code.step == .credentials)
        #expect(code.code.isEmpty)
    }
}
