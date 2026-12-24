import Foundation
import Testing
@testable import Blocwerk

/// A session that is saved but not finished goes on when the training screen opens again, also after the app was killed.
@MainActor
struct TrainingGoesOnTests {
    private let reader = MarkReader(accountId: UUID(), keyTag: "a")
    private let service = SetBySetService()
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let store = TrainingDraftStore(
        defaults: UserDefaults(suiteName: "training-goes-on-\(UUID().uuidString)") ?? .standard)

    private var seat: TrainingSeat {
        TrainingSeat(instance: "test", reader: reader)
    }

    private func pullups(after seconds: TimeInterval = 0) -> PullupLog {
        let time = start.addingTimeInterval(seconds)
        let log = PullupLog(now: { time }, store: store)
        log.open(for: seat)
        return log
    }

    private func addSet(_ reps: Int, to log: PullupLog) async {
        (0..<reps).forEach { _ in log.addRep() }
        log.finishSet()
        await log.autosave(using: service, reader: reader)
    }

    @Test func aSavedSession_GoesOnUnderItsKey_AndFinishEndsIt() async {
        let first = pullups()
        first.stepWeight(by: 2.5)
        await addSet(5, to: first)
        await addSet(4, to: first)

        let later = pullups(after: 3600)
        #expect(later.sets == [5, 4] && later.weight == 2.5 && later.clientRequestId == first.clientRequestId)
        #expect(later.sync.isSaved(later.progress) && later.notice == "Your session goes on.")
        #expect(!store.hasDraft(kind: .pullups, instance: "test", reader: reader), "nothing waits to be sent")
        await addSet(3, to: later)
        #expect(service.saved.count == 1 && service.saved[first.clientRequestId]?.repetitions == 12)
        await later.finish(using: service, reader: reader)
        #expect(later.isFinished && store.all(instance: "test").isEmpty)
        #expect(pullups(after: 3700).sets.isEmpty, "a finished one does not come back")
    }

    @Test func aHangboardSession_GoesOnToo() async {
        func open(at time: Date) -> (HangboardLog, () -> Void) {
            let clock = ClockBox(time)
            let log = HangboardLog(now: { clock.now }, store: store)
            log.open(for: seat)
            return (log, {
                log.start()
                clock.now.addTimeInterval(7)
                log.stop()
            })
        }
        let (first, hang) = open(at: start)
        first.stepEdge(by: -2)
        hang()
        await first.autosave(using: service, reader: reader)
        let (later, hangAgain) = open(at: start.addingTimeInterval(600))
        #expect(later.edgeSize == 18 && later.sets == [7] && later.clientRequestId == first.clientRequestId)
        hangAgain()
        await later.autosave(using: service, reader: reader)
        #expect(service.saved.count == 1 && service.saved[first.clientRequestId]?.durationSeconds == 14)
    }

    @Test func afterTheLongestBreak_ASavedSessionStaysAsItIs() async {
        let first = pullups()
        await addSet(5, to: first)
        #expect(pullups(after: TrainingProgress.longestBreak).sets == [5])
        #expect(pullups(after: TrainingProgress.longestBreak + 1).sets.isEmpty)
        #expect(store.all(instance: "test").isEmpty)
    }

    @Test func aRestoredSession_CanBeDiscarded() async {
        let first = pullups()
        await addSet(5, to: first)
        let later = pullups(after: 60)
        later.discard(instance: "test")
        await later.sendThrownAway(using: service, reader: reader)
        #expect(service.saved.isEmpty && service.gone == [first.clientRequestId] && store.all(instance: "test").isEmpty)
        #expect(pullups(after: 90).sets.isEmpty)
    }

    /// The set after the restart could not be sent: all of it is kept, and known to be there in part.
    @Test func aSetAfterTheRestart_ThatWasNotSent_IsKept() async {
        let first = pullups()
        await addSet(5, to: first)
        let later = pullups(after: 60)
        service.failure = APIError.status(404)
        await addSet(4, to: later)
        #expect(!later.sync.isSaved(later.progress) && !later.sync.savesWhole)
        let third = pullups(after: 120)
        #expect(third.sets == [5, 4] && third.notice == "Restored your unsent session.")
        service.failure = nil
        await third.finish(using: service, reader: reader)
        #expect(service.saved[first.clientRequestId]?.repetitions == 9 && service.whole.isEmpty)
        #expect(store.all(instance: "test").isEmpty)
    }

    /// Without the training screen: signing out of an instance must not ask for the key because of one that has ended.
    @Test func anEndedSession_IsDropped_AnUnsentOneIsNot() async {
        await addSet(5, to: pullups())
        store.dropEnded(instance: "test", at: start.addingTimeInterval(TrainingProgress.longestBreak))
        #expect(store.all(instance: "test").count == 1)
        store.dropEnded(instance: "test", at: start.addingTimeInterval(TrainingProgress.longestBreak + 1))
        #expect(store.all(instance: "test").isEmpty)
        service.failure = APIError.status(500)
        await addSet(4, to: pullups())
        store.dropEnded(instance: "test", at: start.addingTimeInterval(48 * 3600))
        #expect(store.unsentCount(instance: "test", reader: reader) == 1)
    }

    /// 404: it was deleted on the website already.
    @Test(arguments: [nil, .status(404)] as [APIError?])
    func deletingAnActivity_EndsTheSavedSession(failure: APIError?) async {
        let stub = TrainingDeleteStub(now: start, failure: failure)
        let log = PullupLog(now: { [start] in start }, store: store)
        log.open(for: TrainingSeat(instance: stub.cacheIdentity, reader: reader))
        log.addRep()
        log.finishSet()
        store.settle(log.clientRequestId, revision: 1, savedId: UUID(), instance: stub.cacheIdentity)
        #expect(store.all(instance: stub.cacheIdentity).count == 1)
        await ActivityViewModel(service: stub, today: CalendarDay.today(now: start)).deleteActivity(UUID(), drafts: store)
        #expect(store.all(instance: stub.cacheIdentity).isEmpty)
    }

    private final class ClockBox: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }
}
