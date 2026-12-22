import Foundation
import Testing
@testable import Blocwerk

/// A key that stops working keeps the writes; an explicit sign-out deletes those of the account that signs out, no others.
@MainActor
struct SignOutQueueTests {
    private nonisolated static let alex = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10")!
    private nonisolated static let sam = UUID(uuidString: "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a20")!

    private let auth: AuthStore
    private let credentials = InMemoryCredentialStore()
    private let base: URL
    private var partition: String { WallCaches.partition(for: base) }
    private var file: URL { MarkQueueFile.url(partition: partition) }

    init() {
        let (session, base) = StubURLProtocol.session { request in
            let isAlex = request.value(forHTTPHeaderField: "Authorization")?.contains("alex") == true
            let id = (isAlex ? Self.alex : Self.sam).uuidString
            return (200, Data(#"{"id":"\#(id)","displayName":"A","email":"a@x.test","avatarUrl":null,"keyName":"iPhone"}"#.utf8))
        }
        self.base = base
        auth = AuthStore(credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "c"), session: session)
    }

    private func log(tag: String? = nil) -> QueuedMark {
        QueuedMark(wallId: UUID(), boulderId: UUID(), action: .logAttempt(type: .send, requestId: UUID(), at: .now), ownerTag: tag)
    }

    private func signIn(_ key: String) async throws {
        try credentials.save(key, for: base)
        await auth.load(instance: base)
    }

    /// Alex's queue with one log, and Alex's key no longer working.
    private func alexLeavesALog() async throws -> (MarkQueue, QueuedMark) {
        try await signIn("bwk_alex")
        let queue = MarkQueues.queue(for: partition, reader: auth.markReader) { ScriptedMarkWriter([.signedOut]) }
        let left = log()
        queue.add(left)
        await queue.settle()
        auth.keyStoppedWorking("bwk_alex")
        #expect(auth.state == .signedOut && queue.entries.map(\.id) == [left.id])
        return (queue, left)
    }

    @Test func alexsLogsOutliveSamsSignInAndSignOut() async throws {
        let (queue, left) = try await alexLeavesALog()
        defer { try? FileManager.default.removeItem(at: file) }
        try await signIn("bwk_sam")
        let samsWriter = ScriptedMarkWriter([.signedOut])
        queue.signIn(auth.markReader, writer: samsWriter)
        let unclear = log(tag: "earlier")
        let sams = log()
        queue.add(unclear)
        queue.add(sams)
        await queue.settle()
        // The question names only what goes.
        let leaving = try await auth.leavingReader(on: base).marks
        #expect(MarkQueues.unsentCount(for: base, reader: leaving) == 1)

        await auth.signOut()
        #expect(Set(queue.entries.map(\.id)) == [left.id, unclear.id])
        #expect(Set(MarkQueueFile.load(from: file).entries.map(\.id)) == [left.id, unclear.id])

        try await signIn("bwk_alex2")
        let writer = ScriptedMarkWriter([])
        queue.signIn(auth.markReader, writer: writer)
        await queue.settle()
        #expect(writer.sent.withLock { $0.map(\.id) } == [left.id])
        #expect(samsWriter.sent.withLock { $0.map(\.id) } == [sams.id])
        #expect(queue.unclear.map(\.id) == [unclear.id] && queue.entries.count == 1)
    }

    @Test func anInstanceThatIsNotOpenKeepsTheOthersToo() async throws {
        try credentials.save("bwk_sam", for: base)
        let own = log(tag: MarkReader.tag(of: "bwk_sam"))
        var alexs = log(tag: MarkReader.tag(of: "bwk_alex"))
        alexs.ownerId = Self.alex
        let unnamed = log()
        MarkQueueFile(entries: [own, alexs, unnamed]).save(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        await auth.load(instance: URL(string: "https://other.test"))
        let leaving = try await auth.leavingReader(on: base).marks
        #expect(MarkQueues.unsentCount(for: base, reader: leaving) == 1)
        await auth.signOut(of: base)
        #expect(MarkQueueFile.load(from: file).entries.map(\.id) == [alexs.id, unnamed.id])
    }

    /// Face ID cancelled: the count must not be 0, which would sign out and delete without a question.
    @Test func aKeyThatCannotBeReadIsNotTakenAsNothingWaiting() async throws {
        let auth = AuthStore(credentials: LockedCredentialStore(), authenticator: FakeWebAuthenticator.approving(code: "c"))
        #expect(try await auth.leavingReader(on: base) == LeavingReader(), "nothing waits: the key is not asked for")
        let waiting = log(tag: MarkReader.tag(of: "bwk_sam"))
        MarkQueueFile(entries: [waiting]).save(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        await #expect(throws: CredentialStoreError.self) { try await auth.leavingReader(on: base) }
        await auth.signOut(of: base)
        #expect(MarkQueueFile.load(from: file).entries.map(\.id) == [waiting.id])
    }

    /// Without a signal the key cannot be revoked: it must not carry what nobody has claimed.
    @Test func nothingGoesOutBetweenASignOutAndTheNextSignIn() async {
        let sam = MarkReader(accountId: Self.sam, keyTag: "sam")
        let writer = ScriptedMarkWriter([])
        let queue = MarkQueue(writer: writer, file: nil)
        queue.signIn(sam)
        queue.entries = [log()]
        queue.signOut(sam)
        queue.flush()
        await queue.settle()
        #expect(writer.sent.withLock { $0.isEmpty } && queue.entries.count == 1)
    }

    @Test func aWriteOnItsWayAtTheSignOutDoesNotStopTheNextPersonsQueue() async {
        let held = HeldMarkWriter(.applied)
        let queue = MarkQueue(writer: held, file: nil)
        let alex = MarkReader(accountId: Self.alex, keyTag: "alex")
        queue.signIn(alex)
        queue.add(log())
        while await !held.isHolding {
            await Task.yield()
        }
        queue.signOut(alex)
        let writer = ScriptedMarkWriter([])
        queue.signIn(MarkReader(accountId: Self.sam, keyTag: "sam"), writer: writer)
        queue.add(log())
        await queue.settle()
        await held.letGo()
        #expect(writer.sent.withLock { $0.map(\.ownerId) } == [Self.sam] && queue.entries.isEmpty)
    }
}
