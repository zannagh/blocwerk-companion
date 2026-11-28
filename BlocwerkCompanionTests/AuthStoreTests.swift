import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct AuthStoreTests {
    private nonisolated static let account = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":"a@x.test","avatarUrl":null,"keyName":"iPhone: Test"}"#
    private nonisolated static let issued = #"{"token":"bwk_new","keyId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a11","name":"iPhone: Test"}"#

    private func makeStore(
        authenticator: FakeWebAuthenticator = .approving(code: "the-code"),
        handler: @escaping StubURLProtocol.Handler
    ) -> (AuthStore, InMemoryCredentialStore, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let credentials = InMemoryCredentialStore()
        return (AuthStore(credentials: credentials, authenticator: authenticator, session: session), credentials, base)
    }

    @Test func signsInThroughTheDeviceLink() async throws {
        let (auth, credentials, base) = makeStore { request in
            request.url?.path() == "/api/device-link/token"
                ? (200, Data(Self.issued.utf8)) : (200, Data(Self.account.utf8))
        }
        await auth.load(instance: base)
        auth.prepareSignIn()
        await auth.signIn()

        #expect(try credentials.key(for: base) == "bwk_new")
        guard case .signedIn(let account) = auth.state else {
            Issue.record("not signed in: \(auth.state)")
            return
        }
        #expect(account?.displayName == "Alex")

        let exchange = try #require(StubURLProtocol.recorded(for: base).first)
        let body = try #require(exchange.httpBody.flatMap { try JSONSerialization.jsonObject(with: $0) as? [String: String] })
        #expect(body["code"] == "the-code")
        #expect(body["code_verifier"]?.count == 43)
        #expect(body["device"]?.isEmpty == false)
        #expect(exchange.value(forHTTPHeaderField: "Authorization") == nil)
        let me = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(me.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_new")
    }

    @Test func aRefusedCodeLeavesTheUserSignedOut() async throws {
        let (auth, credentials, base) = makeStore { _ in (400, Data(#"{"error":"invalid_grant"}"#.utf8)) }
        await auth.load(instance: base)
        auth.prepareSignIn()
        await auth.signIn()

        #expect(auth.state == .signedOut)
        #expect(auth.notice == DeviceLinkError.exchangeFailed.message)
        #expect(credentials.count == 0)
    }

    @Test func cancellingTheBrowserIsQuiet() async {
        let cancel = FakeWebAuthenticator { _ in .failure(.cancelled) }
        let (auth, _, base) = makeStore(authenticator: cancel) { _ in (500, Data()) }
        await auth.load(instance: base)
        auth.prepareSignIn()
        await auth.signIn()

        #expect(auth.state == .signedOut)
        #expect(auth.notice == nil)
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func a401SignsOutAndForgetsTheKey() async throws {
        let (auth, credentials, base) = makeStore { _ in (401, Data()) }
        try credentials.save("bwk_revoked", for: base)

        await auth.load(instance: base)

        #expect(auth.state == .signedOut)
        #expect(try credentials.key(for: base) == nil)
        #expect(auth.notice != nil)
    }

    @Test func a401ForAReplacedKeyChangesNothing() async throws {
        let (auth, credentials, base) = makeStore { _ in (200, Data(Self.account.utf8)) }
        try credentials.save("bwk_current", for: base)
        await auth.load(instance: base)

        auth.keyStoppedWorking("bwk_old")

        #expect(auth.state.isSignedIn)
        #expect(try credentials.key(for: base) == "bwk_current")
    }

    @Test func signingOutRevokesAndForgetsTheKey() async throws {
        let (auth, credentials, base) = makeStore { request in
            request.httpMethod == "DELETE" ? (204, Data()) : (200, Data(Self.account.utf8))
        }
        try credentials.save("bwk_current", for: base)
        await auth.load(instance: base)

        await auth.signOut()

        let revoke = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(revoke.httpMethod == "DELETE")
        #expect(revoke.url?.path() == "/api/v1/me/api-key")
        #expect(revoke.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_current")
        #expect(auth.state == .signedOut)
        #expect(try credentials.key(for: base) == nil)
    }

    @Test func signingOutOfflineStillForgetsTheKey() async throws {
        let (auth, credentials, base) = makeStore { _ in (503, Data()) }
        try credentials.save("bwk_current", for: base)
        await auth.load(instance: base)
        #expect(auth.state == .signedIn(nil))

        await auth.signOut()

        #expect(auth.state == .signedOut)
        #expect(try credentials.key(for: base) == nil)
    }

    @Test func showsTheCodeBeforeTheBrowserOpensAndSendsItsChallenge() async throws {
        let browser = FakeWebAuthenticator.approving(code: "the-code")
        let (auth, _, base) = makeStore(authenticator: browser) { _ in (500, Data()) }
        await auth.load(instance: base)

        auth.prepareSignIn()
        #expect(auth.state == .confirming)
        #expect(browser.opened.isEmpty)
        let link = try #require(auth.pendingLink)
        #expect(link.matchCode == MatchCode.code(for: link.pkce.challenge))

        await auth.signIn()
        let page = try #require(browser.opened.first)
        let sent = URLComponents(url: page, resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "code_challenge" }?.value
        #expect(sent == link.pkce.challenge)
        #expect(auth.pendingLink == nil)
    }

    @Test func cancellingTheCodeStepOpensNothing() async {
        let browser = FakeWebAuthenticator.approving(code: "the-code")
        let (auth, _, base) = makeStore(authenticator: browser) { _ in (500, Data()) }
        await auth.load(instance: base)

        auth.prepareSignIn()
        auth.cancelSignIn()
        await auth.signIn()

        #expect(auth.state == .signedOut)
        #expect(auth.pendingLink == nil)
        #expect(browser.opened.isEmpty)
    }
}
