import Foundation
import Testing
@testable import Blocwerk

/// Writes that wait on this iPhone while the sign-in changes: never sent as someone else's, never lost.
@MainActor
struct UnsentOwnerTests {
    private nonisolated static let account = #"{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","displayName":"Alex","email":"a@x.test","avatarUrl":null,"keyName":"iPhone"}"#
    private nonisolated static let issued = #"{"token":"bwk_new","keyId":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a11","name":"iPhone"}"#
    private let first = MarkReader.tag(of: "bwk_first")
    private let second = MarkReader.tag(of: "bwk_second")

    private func file() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "queue-\(UUID().uuidString).json")
    }

    private func log(on boulder: UUID = UUID()) -> QueuedMark {
        QueuedMark(wallId: UUID(), boulderId: boulder, action: .logAttempt(type: .send, requestId: UUID(), at: .now))
    }

    /// A queue file with one log made without a signal under the first key, which has stopped working since.
    private func leftBehind(on boulder: UUID = UUID()) async -> URL {
        let url = file()
        let queue = MarkQueue(writer: ScriptedMarkWriter([.signedOut]), file: url)
        queue.signIn(MarkReader(keyTag: first))
        queue.add(log(on: boulder))
        await queue.settle()
        return url
    }

    @Test func aSecondPersonNeitherSendsNorSeesWhatTheFirstLogged() async {
        let boulder = UUID()
        let url = await leftBehind(on: boulder)
        let writer = ScriptedMarkWriter([])
        let queue = MarkQueue(writer: writer, file: url)
        // Before and after the instance says who signed in.
        for reader in [MarkReader(keyTag: second), MarkReader(accountId: UUID(), keyTag: second)] {
            queue.signIn(reader)
            queue.flush()
            await queue.settle()
            #expect(writer.sent.withLock { $0.isEmpty })
            #expect(queue.overlay(for: boulder).isEmpty && queue.own.isEmpty)
            #expect(queue.unclear.count == 1)
        }
        #expect(MarkQueueFile.load(from: url).entries.count == 1)
    }

    @Test func theSamePersonSignedInAgainSendsThemWithOneTap() async {
        let url = await leftBehind()
        let writer = ScriptedMarkWriter([])
        let queue = MarkQueue(writer: writer, file: url)
        let me = MarkReader(accountId: UUID(), keyTag: second)
        queue.signIn(me)
        await queue.settle()
        #expect(writer.sent.withLock { $0.isEmpty } && queue.unclear.count == 1)
        #expect(UnclearWrites.summary(queue.unclear).hasPrefix("1 change on this iPhone was not sent: 1 log ("))

        queue.claimUnclear()
        await queue.settle()
        #expect(writer.sent.withLock { $0.map(\.ownerId) } == [me.accountId])
        #expect(queue.unclear.isEmpty && MarkQueueFile.load(from: url).entries.isEmpty)
    }

    @Test func deletingThemLeavesTheReadersOwn() async {
        let url = await leftBehind()
        let queue = MarkQueue(writer: ScriptedMarkWriter([.signedOut]), file: url)
        queue.signIn(MarkReader(accountId: UUID(), keyTag: second))
        let own = log()
        queue.add(own)
        await queue.settle()
        queue.deleteUnclear()
        #expect(queue.entries.map(\.id) == [own.id])
        #expect(MarkQueueFile.load(from: url).entries.map(\.id) == [own.id])
    }

    @Test func startedWithoutASignalTheLogsGoWithTheSameKeyUnasked() async {
        let url = await leftBehind()
        let writer = ScriptedMarkWriter([])
        let queue = MarkQueue(writer: writer, file: url)
        queue.signIn(MarkReader(keyTag: first))
        await queue.settle()
        #expect(writer.sent.withLock { $0.count } == 1 && queue.entries.isEmpty)
    }

    @Test func onceTheAccountIsKnownItsLogsOutliveTheKey() async {
        let url = await leftBehind()
        let me = UUID()
        let queue = MarkQueue(writer: ScriptedMarkWriter([.signedOut]), file: url)
        queue.signIn(MarkReader(accountId: me, keyTag: first))
        await queue.settle()
        let writer = ScriptedMarkWriter([])
        let later = MarkQueue(writer: writer, file: url)
        later.signIn(MarkReader(accountId: me, keyTag: second))
        await later.settle()
        #expect(writer.sent.withLock { $0.count } == 1 && later.unclear.isEmpty)
    }

    @Test func aNewLogBelongsToTheNewSignInBeforeTheInstanceSaysWhoItIs() async {
        let old = ScriptedMarkWriter([.signedOut])
        let queue = MarkQueue(writer: old, file: nil)
        let alex = UUID()
        queue.signIn(MarkReader(accountId: alex, keyTag: first))
        queue.add(log())
        await queue.settle()

        let writer = ScriptedMarkWriter([.signedOut])
        queue.signIn(MarkReader(keyTag: second), writer: writer)
        let fresh = log()
        queue.add(fresh)
        await queue.settle()
        #expect(writer.sent.withLock { $0.map(\.id) } == [fresh.id])
        #expect(queue.own.map(\.id) == [fresh.id] && queue.own.first?.ownerId == nil)

        let sam = UUID()
        queue.signIn(MarkReader(accountId: sam, keyTag: second))
        await queue.settle()
        #expect(writer.sent.withLock { $0.map(\.ownerId) } == [nil, sam])
        // Alex's stays for Alex.
        #expect(queue.entries.map(\.ownerId) == [alex])
    }

    @Test func aNewKeySendsWithoutARestartAlsoWhileTheOldOneIsAsking() async {
        let me = UUID()
        let held = HeldMarkWriter()
        let queue = MarkQueue(writer: held, file: nil)
        queue.signIn(MarkReader(accountId: me, keyTag: first))
        queue.add(log())
        while await !held.isHolding {
            await Task.yield()
        }
        let writer = ScriptedMarkWriter([])
        queue.signIn(MarkReader(accountId: me, keyTag: second), writer: writer)
        await held.letGo()
        await queue.settle()
        #expect(writer.sent.withLock { $0.count } == 1 && queue.entries.isEmpty)
    }

    // MARK: Updating the app with writes waiting

    /// Written by a build without key fingerprints: one write with an account, one without.
    private func oldFile(on base: URL) throws -> URL {
        let url = MarkQueueFile.url(partition: WallCaches.partition(for: base))
        let old = """
            {"entries":[
              {"id":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A01","wallId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A02",
               "boulderId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A03","action":{"setFavorite":{"_0":true}},"createdAt":787000000},
              {"id":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A04","wallId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A02",
               "boulderId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A03","action":{"setProject":{"_0":true}},"createdAt":787000000,
               "ownerId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A10"}],
             "ratings":[]}
            """
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(old.utf8).write(to: url)
        return url
    }

    private func store() -> (AuthStore, InMemoryCredentialStore, URL) {
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path() == "/api/device-link/token" ? (200, Data(Self.issued.utf8)) : (200, Data(Self.account.utf8))
        }
        let credentials = InMemoryCredentialStore()
        let auth = AuthStore(credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "c"), session: session)
        return (auth, credentials, base)
    }

    @Test func anUpdateKeepsTheOldQueueAndSendsItWithTheKeyFromBefore() async throws {
        let (auth, credentials, base) = store()
        let url = try oldFile(on: base)
        defer { try? FileManager.default.removeItem(at: url) }
        try credentials.save("bwk_first", for: base)
        await auth.load(instance: base)
        let stored = MarkQueueFile.load(from: url).entries
        #expect(stored.count == 2 && stored.map(\.ownerTag) == [first, nil])
        #expect(try !String(contentsOf: url, encoding: .utf8).contains("bwk_"))

        let writer = ScriptedMarkWriter([])
        let queue = MarkQueue(writer: writer, file: url)
        queue.signIn(auth.markReader)
        await queue.settle()
        #expect(writer.sent.withLock { $0.count } == 2 && queue.entries.isEmpty)
    }

    @Test func anUpdateWithTheOldKeyGoneAsks() async throws {
        let (auth, _, base) = store()
        let url = try oldFile(on: base)
        defer { try? FileManager.default.removeItem(at: url) }
        await auth.load(instance: base)
        auth.prepareSignIn()
        await auth.signIn()
        // Started again: the key of the new sign-in must not pass for the one from before.
        await auth.load(instance: base)
        let writer = ScriptedMarkWriter([])
        let queue = MarkQueue(writer: writer, file: url)
        queue.signIn(auth.markReader)
        await queue.settle()
        #expect(writer.sent.withLock { $0.count } == 1)
        #expect(queue.unclear.count == 1 && queue.entries.count == 1)
    }

    @Test func theFingerprintIsNoPartOfTheKey() {
        let key = "bwk_0123456789abcdef0123456789abcdef"
        let tag = MarkReader.tag(of: key)
        #expect(tag.count == 16 && !key.contains(tag) && tag == MarkReader.tag(of: key) && tag != MarkReader.tag(of: key + "0"))
    }
}
