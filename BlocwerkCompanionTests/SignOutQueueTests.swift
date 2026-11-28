import Foundation
import Testing
@testable import Blocwerk

/// A key that stops working keeps the writes for the same account; only an explicit sign-out throws them away.
@MainActor
struct SignOutQueueTests {
    @Test func a401KeepsTheQueueAndSignOutDiscardsIt() async throws {
        let (session, base) = StubURLProtocol.session { _ in (401, Data()) }
        let credentials = InMemoryCredentialStore()
        try credentials.save("bwk_old", for: base)
        let auth = AuthStore(credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "c"), session: session)
        await auth.load(instance: base)
        let partition = WallCaches.partition(for: base)
        let queue = MarkQueues.queue(for: partition) { ScriptedMarkWriter([.signedOut]) }
        queue.add(QueuedMark(wallId: UUID(), boulderId: UUID(), action: .setFavorite(true)))
        await queue.settle()

        auth.keyStoppedWorking("bwk_old")
        #expect(auth.state == .signedOut)
        #expect(MarkQueues.unsentCount(for: base) == 1)

        try credentials.save("bwk_new", for: base)
        await auth.load(instance: base)
        await auth.signOut()
        #expect(MarkQueues.unsentCount(for: base) == 0)
        #expect(queue.entries.isEmpty)
    }
}
