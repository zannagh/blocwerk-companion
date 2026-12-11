import Foundation
import Testing
@testable import Blocwerk

/// Signing out removes the push token first, but never waits long for it.
@MainActor
struct PushSignOutTests {
    private let defaults = UserDefaults(suiteName: "PushSignOutTests-\(UUID().uuidString)")!
    private let memory = HealthMemory(
        directory: FileManager.default.temporaryDirectory.appending(path: "push-\(UUID().uuidString)", directoryHint: .isDirectory))

    @Test func theTokenGoesBeforeTheKey() async throws {
        let (auth, base) = try await signedIn()

        await auth.signOut()

        let sent = StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
        let token = try #require(sent.firstIndex(of: "DELETE /api/v1/me/devices/apns"))
        let key = try #require(sent.firstIndex(of: "DELETE /api/v1/me/api-key"))
        #expect(token < key)
    }

    @Test func signingOutAnyway_doesNotWaitForTheTokenRemoval() async throws {
        let (auth, base) = try await signedIn()
        auth.healthSendFailed.insert(base)

        await auth.signOut()

        #expect(!StubURLProtocol.recorded(for: base).contains { $0.url?.path() == "/api/v1/me/devices/apns" })
        #expect(auth.state == .signedOut)
    }

    @Test func aRemovalThatHangsIsGivenUp() async {
        let instance = URL(string: "https://quiet.test")!
        let client = APIClient(baseURL: instance, authorizer: BearerAuthorizer(key: "bwk_abc"), session: SilentURLProtocol.session())
        let push = PushCenter(defaults: defaults)
        push.memory = PushRegistrationMemory(defaults: defaults)
        push.signOutWait = .milliseconds(200)
        let started = ContinuousClock.now

        await push.unregister(client: client, instance: instance)

        #expect(ContinuousClock.now - started < .seconds(5))
    }

    private func signedIn() async throws -> (AuthStore, URL) {
        let (session, base) = StubURLProtocol.session { _ in (204, Data()) }
        let credentials = InMemoryCredentialStore()
        let auth = AuthStore(credentials: credentials, session: session)
        auth.healthMemory = memory
        auth.healthSync = HealthSync(source: FakeHealthWorkoutSource(), memory: memory)
        let push = PushCenter(defaults: defaults)
        push.memory = PushRegistrationMemory(defaults: defaults)
        auth.beforeSignOut = { client, instance in
            await push.unregister(client: client, instance: instance)
        }
        try credentials.save("bwk_one", for: base)
        await auth.load(instance: base)
        return (auth, base)
    }
}
