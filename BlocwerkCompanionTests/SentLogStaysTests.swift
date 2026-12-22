import Foundation
import Testing
@testable import Blocwerk

/// A log the instance has taken stays in the boulder's activity until the instance lists it; else it would be entered twice.
@MainActor
struct SentLogStaysTests {
    private let wall = UUID()
    private let boulder = UUID()

    private func mark(_ action: MarkAction) -> QueuedMark {
        QueuedMark(wallId: wall, boulderId: boulder, action: action)
    }

    private func sent(_ action: MarkAction) async -> MarkQueue {
        let queue = MarkQueue(writer: ScriptedMarkWriter([]), file: nil)
        queue.add(mark(action))
        await queue.settle()
        return queue
    }

    private func logs(_ queue: MarkQueue) -> Int {
        QueuedGo.goes(in: queue.activityOverlay(for: boulder), waiting: [], reader: nil).count
    }

    private func page(telling queue: MarkQueue) -> ActivityLogModel {
        let model = ActivityLogModel(wallId: wall, boulderId: boulder, pageSize: 5)
        model.queue = queue
        return model
    }

    @Test func itStaysWhileTheActivityCannotBeRead() async {
        let queue = await sent(.logAttempt(type: .send, requestId: UUID(), at: .now))
        let model = page(telling: queue)
        let log = MoodyActivityLog()
        #expect(logs(queue) == 1)

        // The wall was read, the activity was not, and half a minute went by.
        queue.settled(wall, readStartedAt: .distantFuture)
        queue.now = { .now.addingTimeInterval(MarkQueue.appliedLifetime + 5) }
        await model.refresh(from: log)
        #expect(model.failure != nil && logs(queue) == 1)

        await log.set(.saved)
        await model.refresh(from: log)
        #expect(model.current != nil && logs(queue) == 1, "the rows saved on the phone do not have it")

        await log.set(.fresh)
        await model.refresh(from: log)
        #expect(logs(queue) == 0)
    }

    /// The page opened next has only the saved rows, with the log: the queue must have let go of it by itself.
    @Test func onceListedItIsNotShownTwiceOnAPageOpenedLater() async {
        let queue = await sent(.logAttempt(type: .send, requestId: UUID(), at: .now))
        let log = MoodyActivityLog()
        await log.set(.fresh)
        await page(telling: queue).refresh(from: log)
        await log.set(.saved)
        await page(telling: queue).refresh(from: log)
        #expect(queue.unlisted.isEmpty && logs(queue) == 0)
    }

    @Test func anOlderPageDoesNotListIt() async {
        let queue = await sent(.logAttempt(type: .send, requestId: UUID(), at: .now))
        let model = page(telling: queue)
        let log = MoodyActivityLog()
        await log.set(.fresh)
        await model.load(page: 1, from: log)
        #expect(model.current?.page == 1 && logs(queue) == 1)
        await model.load(page: 0, from: log)
        #expect(logs(queue) == 0)
    }

    @Test func aReadFromBeforeItWasSentDoesNotListIt() async {
        let before = Date.now
        let queue = await sent(.logAttempt(type: .send, requestId: UUID(), at: .now))
        queue.listed(boulder, readStartedAt: before)
        #expect(logs(queue) == 1)
        queue.listed(UUID(), readStartedAt: .distantFuture)
        #expect(queue.unlisted.count == 1, "another boulder's activity does not list it")
        queue.listed(boulder, readStartedAt: .distantFuture)
        #expect(queue.unlisted.isEmpty)
    }

    @Test func aDeletedLogDoesNotComeBackEither() async {
        let id = UUID()
        let queue = await sent(.deleteAttempt(id: id))
        queue.settled(wall, readStartedAt: .distantFuture)
        #expect(QueuedGo.deletedAttempts(in: queue.activityOverlay(for: boulder)) == [id])
    }

    @Test func aFavouriteIsNoActivityAndSigningOutForgetsAll() async {
        #expect(await sent(.setFavorite(true)).unlisted.isEmpty)
        let queue = await sent(.logAttempt(type: .send, requestId: UUID(), at: .now))
        queue.discard()
        #expect(queue.unlisted.isEmpty)
    }
}
