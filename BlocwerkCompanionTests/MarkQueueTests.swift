import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct MarkQueueTests {
    private func file() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "queue-\(UUID().uuidString).json")
    }

    private func mark(_ action: MarkAction, boulder: UUID = UUID()) -> QueuedMark {
        QueuedMark(wallId: UUID(), boulderId: boulder, action: action)
    }

    @Test func sendsInOrderAndReportsEachWrite() async {
        let writer = ScriptedMarkWriter([])
        let queue = MarkQueue(writer: writer, file: file())
        var applied: [QueuedMark] = []
        queue.onApplied = { applied.append($0) }
        let first = mark(.setFavorite(true))
        let second = mark(.setFavorite(false))
        queue.add(first)
        queue.add(second)
        await queue.settle()
        #expect(writer.sent.withLock { $0.map(\.id) } == [first.id, second.id])
        #expect(applied.map(\.id) == [first.id, second.id])
        #expect(queue.entries.isEmpty)
    }

    @Test func aTermsRefusalParksOnlyThatWriteAndTheRestStillGo() async {
        let writer = ScriptedMarkWriter([.needsTerms])
        let queue = MarkQueue(writer: writer, file: file())
        let owner = UUID()
        queue.signIn(MarkReader(accountId: owner))
        var asked: [UUID?] = []
        queue.onTermsRequired = { asked.append($0) }
        let comment = mark(.addComment(text: "hi", requestId: UUID()))
        let rating = mark(.setRating(stars: 4))
        queue.add(comment)
        queue.add(rating)
        await queue.settle()

        #expect(asked == [owner])
        #expect(queue.entries.map(\.id) == [comment.id])
        #expect(queue.parkedForTerms == [comment.id])
        #expect(queue.refusals.isEmpty)
        #expect(writer.sent.withLock { $0.map(\.id) } == [comment.id, rating.id])

        // A later write or flush neither resends the parked comment nor asks again.
        queue.add(mark(.setFavorite(true)))
        queue.flush()
        await queue.settle()
        #expect(asked.count == 1)
        #expect(writer.sent.withLock { $0.count } == 3)
        #expect(queue.entries.map(\.id) == [comment.id])
    }

    @Test func agreeingSendsTheParkedWriteAgain() async {
        let writer = ScriptedMarkWriter([.needsTerms])
        let queue = MarkQueue(writer: writer, file: file())
        let comment = mark(.addComment(text: "hi", requestId: UUID()))
        queue.add(comment)
        await queue.settle()
        #expect(queue.entries.map(\.id) == [comment.id])

        queue.resumeAfterTerms()
        await queue.settle()

        #expect(queue.entries.isEmpty)
        #expect(queue.parkedForTerms.isEmpty)
        #expect(writer.sent.withLock { $0.map(\.id) } == [comment.id, comment.id])
    }

    @Test func keepsAWriteThatCannotGoAndRetriesItFirst() async {
        let writer = ScriptedMarkWriter([.retry, .retry])
        let queue = MarkQueue(writer: writer, file: file())
        let waits = Recorder<Duration>()
        queue.jitter = { 0 }
        queue.wait = { _ = waits.add($0) }
        let first = mark(.setProject(true))
        queue.add(first)
        queue.add(mark(.setProject(false)))
        await queue.settle()
        // Retried with the network back-off, never overtaken by the second write.
        #expect(writer.sent.withLock { $0.prefix(3).map(\.id) } == [first.id, first.id, first.id])
        #expect(queue.entries.isEmpty)
        #expect(waits.all == [.seconds(2.5), .seconds(15)])
    }

    @Test func dropsARefusedWriteAndSaysWhy() async {
        let queue = MarkQueue(writer: ScriptedMarkWriter([.permanent("Boulder not found")]), file: file())
        queue.wait = { _ in }
        queue.add(mark(.addComment(text: "x", requestId: UUID())))
        queue.add(mark(.setFavorite(true)))
        await queue.settle()
        #expect(queue.entries.isEmpty)
        #expect(queue.failure == "Boulder not found")
    }

    @Test func survivesARestartAndStopsWhenSignedOut() async {
        let url = file()
        let boulder = UUID()
        let offline = MarkQueue(writer: ScriptedMarkWriter([.signedOut]), file: url)
        offline.add(mark(.setRating(stars: 5), boulder: boulder))
        await offline.settle()
        #expect(offline.entries.count == 1)
        let restarted = MarkQueue(writer: ScriptedMarkWriter([]), file: url)
        #expect(restarted.entries.count == 1)
        #expect(restarted.rating(for: boulder) == 5)
        #expect(restarted.ratings[boulder] == nil)
        restarted.flush()
        await restarted.settle()
        #expect(restarted.entries.isEmpty)
        #expect(MarkQueueFile.load(from: url).entries.isEmpty)
    }

    @Test func aSignOutDiscardsTheWrites() async {
        let partition = "discard-\(UUID().uuidString)"
        let queue = MarkQueues.queue(for: partition) { ScriptedMarkWriter([.signedOut]) }
        queue.add(mark(.setFavorite(true)))
        await queue.settle()
        MarkQueues.discard(partition)
        #expect(queue.entries.isEmpty)
        #expect(MarkQueueFile.load(from: MarkQueueFile.url(partition: partition)).entries.isEmpty)
        #expect(MarkQueues.queue(for: partition) { ScriptedMarkWriter([]) } !== queue)
        MarkQueues.discard(partition)
    }

    @Test func onlyTheAccountThatMadeAWriteSendsIt() async {
        let writer = ScriptedMarkWriter([])
        let queue = MarkQueue(writer: writer, file: file())
        let alex = UUID()
        queue.signIn(MarkReader(accountId: alex))
        queue.add(mark(.setFavorite(true)))
        await queue.settle()
        #expect(writer.sent.withLock { $0.count } == 1)
        queue.signIn(MarkReader(accountId: UUID()))
        queue.add(QueuedMark(wallId: UUID(), boulderId: UUID(), action: .setProject(true), ownerId: alex))
        await queue.settle()
        #expect(writer.sent.withLock { $0.count } == 1)
        #expect(queue.entries.count == 1)
        queue.signIn(MarkReader(accountId: alex))
        await queue.settle()
        #expect(queue.entries.isEmpty)
    }

    @Test func aRefusedRatingFallsBack() async {
        let boulder = UUID()
        let queue = MarkQueue(writer: ScriptedMarkWriter([.applied, .permanent("No.")]), file: file())
        queue.add(mark(.setRating(stars: 3), boulder: boulder))
        await queue.settle()
        queue.settled(UUID(), readStartedAt: .distantFuture)
        queue.add(mark(.setRating(stars: 5), boulder: boulder))
        #expect(queue.rating(for: boulder) == 5)
        await queue.settle()
        #expect(queue.rating(for: boulder) == 3)
    }

    @Test func anAppliedWriteStaysShownUntilItsWallIsReadAgain() async {
        let wall = UUID()
        let boulder = UUID()
        let queue = MarkQueue(writer: ScriptedMarkWriter([]), file: file())
        var clock = Date.now
        queue.now = { clock }
        queue.add(QueuedMark(wallId: wall, boulderId: boulder, action: .setFavorite(true)))
        await queue.settle()
        #expect(queue.pending(for: boulder).isEmpty)
        #expect(queue.overlay(for: boulder).count == 1)
        // A read that started before the write was applied does not have it yet.
        queue.settled(wall, readStartedAt: clock.addingTimeInterval(-1))
        #expect(queue.overlay(for: boulder).count == 1)
        queue.settled(wall, readStartedAt: clock.addingTimeInterval(1))
        #expect(queue.overlay(for: boulder).isEmpty)
        queue.add(QueuedMark(wallId: wall, boulderId: boulder, action: .setFavorite(false)))
        await queue.settle()
        clock = clock.addingTimeInterval(MarkQueue.appliedLifetime + 1)
        #expect(queue.overlay(for: boulder).isEmpty)
    }

    @Test func anUnreadableFileIsKeptAside() throws {
        let url = file()
        try Data("not json".utf8).write(to: url)
        #expect(MarkQueueFile.load(from: url).entries.isEmpty)
        let folder = url.deletingLastPathComponent()
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path())
        let stem = url.deletingPathExtension().lastPathComponent
        #expect(names.contains { $0.hasPrefix(stem) && $0.contains("unreadable") })
    }

    @Test func theQueueFolderIsNotBackedUp() throws {
        let url = MarkQueueFile.url(partition: "backup-\(UUID().uuidString)")
        MarkQueueFile().save(to: url)
        let values = try url.deletingLastPathComponent().resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
        try FileManager.default.removeItem(at: url)
    }
}
