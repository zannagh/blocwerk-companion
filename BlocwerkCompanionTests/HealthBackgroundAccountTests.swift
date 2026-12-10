import Foundation
import Testing
@testable import Blocwerk

/// The account a background Health check uses goes with the key it belonged to, so a check never uses one account's
/// memory with another account's key.
@MainActor
struct HealthBackgroundAccountTests {
    private nonisolated static let alex = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10")!
    private nonisolated static let account = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":"a@x.test","avatarUrl":null,"keyName":"iPhone: Test"}"#
    private nonisolated static let issued = #"{"token":"bwk_new","keyId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a11","name":"iPhone: Test"}"#

    private let defaults = UserDefaults(suiteName: "health-background-\(UUID().uuidString)")!

    /// Signed in with a stored key, and an account remembered for the instance.
    private func signedIn(
        remembered: UUID, handler: @escaping StubURLProtocol.Handler
    ) async throws -> (AuthStore, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let credentials = InMemoryCredentialStore()
        try credentials.save("bwk_current", for: base)
        let auth = AuthStore(credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "the-code"), session: session)
        auth.backgroundAccounts = defaults
        HealthBackgroundAccount.remember(remembered, on: base, defaults: defaults)
        await auth.load(instance: base)
        return (auth, base)
    }

    @Test func signingOut_forgetsIt() async throws {
        let (auth, base) = try await signedIn(remembered: Self.alex) { request in
            request.httpMethod == "DELETE" ? (204, Data()) : (200, Data(Self.account.utf8))
        }
        #expect(HealthBackgroundAccount.account(on: base, defaults: defaults) == Self.alex)

        await auth.signOut()
        #expect(HealthBackgroundAccount.account(on: base, defaults: defaults) == nil)
    }

    @Test func aKeyThatStopsWorking_forgetsIt() async throws {
        let (_, base) = try await signedIn(remembered: Self.alex) { _ in (401, Data()) }
        #expect(HealthBackgroundAccount.account(on: base, defaults: defaults) == nil)
    }

    @Test func anotherAccountNamedByTheInstance_forgetsIt() async throws {
        let (_, base) = try await signedIn(remembered: UUID()) { _ in (200, Data(Self.account.utf8)) }
        #expect(HealthBackgroundAccount.account(on: base, defaults: defaults) == nil)
    }

    @Test func theSameAccount_keepsIt() async throws {
        let (_, base) = try await signedIn(remembered: Self.alex) { _ in (200, Data(Self.account.utf8)) }
        #expect(HealthBackgroundAccount.account(on: base, defaults: defaults) == Self.alex)
    }

    @Test func aNewKey_forgetsIt() async throws {
        let (auth, base) = try await signedIn(remembered: Self.alex) { request in
            request.url?.path() == "/api/device-link/token"
                ? (200, Data(Self.issued.utf8)) : (503, Data())
        }
        auth.state = .signedOut
        auth.prepareSignIn()
        await auth.signIn()
        #expect(HealthBackgroundAccount.account(on: base, defaults: defaults) == nil)
    }

    @Test func theBackgroundCheck_skipsWithoutARememberedAccount() async throws {
        let (session, base) = StubURLProtocol.session { _ in (503, Data()) }
        let credentials = InMemoryCredentialStore()
        try credentials.save("bwk_current", for: base)
        let auth = AuthStore(credentials: credentials, session: session)
        auth.backgroundAccounts = defaults
        defaults.set(base.absoluteString, forKey: "activeInstance")
        let instances = InstanceStore(defaults: defaults, auth: auth)
        let lock = AppLock(armed: false, authenticator: RefusingBiometricAuthenticator())

        #expect(await HealthBackgroundService.current(instances, lock) == nil)
        #expect(auth.state == .signedIn(nil))

        HealthBackgroundAccount.remember(Self.alex, on: base, defaults: defaults)
        let service = try #require(await HealthBackgroundService.current(instances, lock) as? APIHealthService)
        #expect(service.accountId == Self.alex)
    }
}
