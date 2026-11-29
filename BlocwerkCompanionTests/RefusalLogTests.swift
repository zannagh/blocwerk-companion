import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct RefusalLogTests {
    private func file() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "queue-\(UUID().uuidString).json")
    }

    private func mark(_ action: MarkAction) -> QueuedMark {
        QueuedMark(wallId: UUID(), boulderId: UUID(), action: action)
    }

    @Test func everyRefusalIsKeptNewestFirstAndSurvivesARestart() async {
        let url = file()
        let queue = MarkQueue(
            writer: ScriptedMarkWriter([.permanent("Boulder not found"), .permanent("Too long")]), file: url)
        queue.wait = { _ in }
        queue.add(mark(.setFavorite(true)))
        queue.add(mark(.addComment(text: "x", requestId: UUID())))
        await queue.settle()
        #expect(queue.refusals.map(\.message) == ["Too long", "Boulder not found"])
        #expect(queue.refusals.map(\.kind) == ["Comment", "Favourite"])
        #expect(queue.failure == "Too long")
        let reopened = MarkQueue(writer: ScriptedMarkWriter([]), file: url)
        #expect(reopened.refusals.map(\.message) == ["Too long", "Boulder not found"])
        // A new change does not wipe the log; dismissing does, one or all.
        reopened.dismissRefusal(reopened.refusals[0].id)
        #expect(reopened.refusals.map(\.message) == ["Boulder not found"])
        reopened.dismissFailure()
        #expect(reopened.refusals.isEmpty && MarkQueue(writer: ScriptedMarkWriter([]), file: url).refusals.isEmpty)
    }

    @Test func theLogIsBounded() async {
        let queue = MarkQueue(
            writer: ScriptedMarkWriter(Array(repeating: .permanent("No"), count: MarkQueue.refusalLimit + 5)), file: file())
        queue.wait = { _ in }
        for _ in 0..<(MarkQueue.refusalLimit + 5) {
            queue.add(mark(.setProject(true)))
        }
        await queue.settle()
        #expect(queue.refusals.count == MarkQueue.refusalLimit)
    }

    @Test func aFileFromBeforeTheLogStillLoads() throws {
        let url = file()
        // As the queue wrote it before the log: UUID-keyed ratings encode as a flat array.
        let old = #"{"entries":[],"ratings":["\#(UUID().uuidString)",4]}"#
        try Data(old.utf8).write(to: url)
        let loaded = MarkQueueFile.load(from: url)
        #expect(loaded.refusals.isEmpty && loaded.ratings.count == 1 && FileManager.default.fileExists(atPath: url.path()))
    }

    @Test func thePillListsEachRefusalWithItsOwnId() async {
        let queue = MarkQueue(writer: ScriptedMarkWriter([.permanent("A"), .permanent("B")]), file: file())
        queue.wait = { _ in }
        queue.add(mark(.setRating(stars: 3)))
        queue.add(mark(.setFavorite(false)))
        await queue.settle()
        let snapshot = SyncSources.read(instance: nil, isSignedIn: true, isOnline: true, queue: queue, jobs: [])
        #expect(snapshot.rejected.map(\.message) == ["B", "A"])
        #expect(snapshot.rejected.map(\.id) == queue.refusals.map { "mark:\($0.id.uuidString)" })
    }
}
