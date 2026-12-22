import Foundation
import Testing
@testable import Blocwerk

/// Writes that wait on this iPhone while the sign-in changes: never sent as someone else's, never lost.
@MainActor
struct UnsentOwnerTests {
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
        #expect(UnclearWrites.summary(queue.unclear.map(UnclearItem.init)).hasPrefix("1 change on this iPhone was not sent: 1 log ("))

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

    /// After an account merge the same key answers with the other account: the logs go, and carry the new account.
    @Test func afterAnAccountMergeTheLogsStillGo() async {
        let url = await leftBehind()
        let queue = MarkQueue(writer: ScriptedMarkWriter([.signedOut]), file: url)
        queue.signIn(MarkReader(accountId: UUID(), keyTag: first))
        await queue.settle()

        let merged = MarkReader(accountId: UUID(), keyTag: first)
        let writer = ScriptedMarkWriter([])
        let later = MarkQueue(writer: writer, file: url)
        later.signIn(merged)
        await later.settle()
        #expect(writer.sent.withLock { $0.map(\.ownerId) } == [merged.accountId])
        #expect(later.entries.isEmpty)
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
    private func oldFile() throws -> URL {
        let url = file()
        let old = """
            {"entries":[
              {"id":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A01","wallId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A02",
               "boulderId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A03","action":{"setFavorite":{"_0":true}},"createdAt":787000000},
              {"id":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A04","wallId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A02",
               "boulderId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A03","action":{"setProject":{"_0":true}},"createdAt":787000000,
               "ownerId":"6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A10"}],
             "ratings":[]}
            """
        try Data(old.utf8).write(to: url)
        return url
    }

    @Test func anUpdateSendsWhatHasANameAndAsksAboutTheRest() async throws {
        let url = try oldFile()
        let writer = ScriptedMarkWriter([])
        let queue = MarkQueue(writer: writer, file: url)
        // Before the instance says who it is, nothing proves whose they are.
        queue.signIn(MarkReader(keyTag: first))
        await queue.settle()
        #expect(writer.sent.withLock { $0.isEmpty } && queue.unclear.count == 1)

        let me = MarkReader(accountId: UUID(uuidString: "6F1C1A52-6D55-4BB4-9B39-1F0F7D1B8A10"), keyTag: first)
        queue.signIn(me)
        await queue.settle()
        #expect(writer.sent.withLock { $0.map(\.action) } == [.setProject(true)])
        #expect(writer.sent.withLock { $0.map(\.ownerId) } == [me.accountId])
        #expect(queue.unclear.count == 1 && MarkQueueFile.load(from: url).entries.count == 1)

        queue.claimUnclear()
        await queue.settle()
        #expect(writer.sent.withLock { $0.count } == 2 && queue.entries.isEmpty)
    }

    @Test func anAnswerForTheFirstPersonDoesNotHoldBackTheSecondOnesRules() async {
        let held = HeldMarkWriter(.needsTerms)
        let queue = MarkQueue(writer: held, file: nil)
        var asked: [UUID?] = []
        queue.onTermsRequired = { asked.append($0) }
        queue.signIn(MarkReader(accountId: UUID(), keyTag: first))
        queue.add(log())
        while await !held.isHolding {
            await Task.yield()
        }
        let sam = UUID()
        queue.signIn(MarkReader(accountId: sam, keyTag: second), writer: ScriptedMarkWriter([.needsTerms]))
        let sams = log()
        queue.add(sams)
        await held.letGo()
        await queue.settle()
        #expect(asked == [sam] && queue.parkedForTerms == [sams.id] && queue.entries.count == 2)
    }

    @Test func theFingerprintIsNoPartOfTheKey() {
        let key = "bwk_0123456789abcdef0123456789abcdef"
        let tag = MarkReader.tag(of: key)
        #expect(tag.count == 16 && !key.contains(tag) && tag == MarkReader.tag(of: key) && tag != MarkReader.tag(of: key + "0"))
    }
}
