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
        #expect(restarted.ratings[boulder] == 5)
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
}
