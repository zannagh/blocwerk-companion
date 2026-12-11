import Foundation
import Testing
@testable import Blocwerk

/// Switching notifications off on this iPhone: every instance that has the token hears of it, and one that could not be
/// reached hears of it on a later return to the app.
@MainActor
struct PushSwitchOffTests {
    private let defaults = UserDefaults(suiteName: "PushSwitchOffTests-\(UUID().uuidString)")!
    private let credentials = InMemoryCredentialStore()

    @Test func everyInstanceThatGotTheTokenHearsOfIt() async throws {
        let (session, first) = StubURLProtocol.session { _ in (204, Data()) }
        let (_, second) = StubURLProtocol.session { _ in (204, Data()) }
        let (_, never) = StubURLProtocol.session { _ in (204, Data()) }
        let (auth, push) = try setUp(session: session, signedIn: [first, second, never])
        push.memory.remember(instance: first, token: "t", keyTag: "k1")
        push.memory.remember(instance: second, token: "t", keyTag: "k2")

        await push.switchOff(instances: [first, second, never], auth: auth)

        #expect(deletes(first) == 1)
        #expect(deletes(second) == 1)
        #expect(deletes(never) == 0)
        #expect(!push.memory.hasPendingDelete(instance: first))
        #expect(!push.memory.hasPendingDelete(instance: second))
    }

    @Test func aFailedRemovalIsSentAgainLater() async throws {
        // The first answer is a 503, the next ones succeed.
        let (session, base) = StubURLProtocol.session { request in
            let host = URL(string: "https://\(request.url?.host() ?? "")")!
            return StubURLProtocol.recorded(for: host).count == 1 ? (503, Data()) : (204, Data())
        }
        let (auth, push) = try setUp(session: session, signedIn: [base])
        push.memory.remember(instance: base, token: "t", keyTag: "k")

        await push.switchOff(instances: [base], auth: auth)
        #expect(push.memory.hasPendingDelete(instance: base))
        #expect(!push.memory.wasSent(instance: base))

        await push.sendPendingDeletes(instances: [base], auth: auth)
        #expect(deletes(base) == 2)
        #expect(!push.memory.hasPendingDelete(instance: base))
    }

    @Test func signedOutThereOrKeyRefused_theRemovalIsDone() async throws {
        let (session, refusing) = StubURLProtocol.session { _ in (401, Data()) }
        let (_, signedOut) = StubURLProtocol.session { _ in (204, Data()) }
        let (auth, push) = try setUp(session: session, signedIn: [refusing])
        push.memory.setPendingDelete(true, instance: refusing)
        push.memory.setPendingDelete(true, instance: signedOut)

        await push.sendPendingDeletes(instances: [refusing, signedOut], auth: auth)

        #expect(!push.memory.hasPendingDelete(instance: refusing))
        #expect(!push.memory.hasPendingDelete(instance: signedOut))
        #expect(deletes(signedOut) == 0)
    }

    @Test func turnedOnAgain_nothingIsRemoved() async throws {
        let (session, base) = StubURLProtocol.session { _ in (204, Data()) }
        let (auth, push) = try setUp(session: session, signedIn: [base])
        push.memory.setPendingDelete(true, instance: base)
        push.isOffOnThisDevice = false
        push.authorization = .authorized
        push.token = "t"

        await push.sendPendingDeletes(instances: [base], auth: auth)
        #expect(deletes(base) == 0)

        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_one"), session: session)
        await push.sync(client: client, instance: base, keyTag: "k")
        #expect(!push.memory.hasPendingDelete(instance: base))
    }

    private func setUp(session: URLSession, signedIn: [URL]) throws -> (AuthStore, PushCenter) {
        for instance in signedIn {
            try credentials.save("bwk_one", for: instance)
        }
        let auth = AuthStore(credentials: credentials, session: session)
        let push = PushCenter(defaults: defaults)
        push.memory = PushRegistrationMemory(defaults: defaults)
        push.isOffOnThisDevice = true
        return (auth, push)
    }

    private func deletes(_ base: URL) -> Int {
        StubURLProtocol.recorded(for: base).count { $0.httpMethod == "DELETE" && $0.url?.path() == "/api/v1/me/devices/apns" }
    }
}
