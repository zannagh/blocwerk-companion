import Foundation
import Testing
@testable import Blocwerk

/// Each set is saved when it is finished, and none is lost or saved twice on the way.
@MainActor
struct TrainingSetBySetTests {
    private let reader = MarkReader(accountId: UUID(), keyTag: "a")
    private let service = SetBySetService()
    private let store = TrainingDraftStore(
        defaults: UserDefaults(suiteName: "training-sets-\(UUID().uuidString)") ?? .standard)

    private func opened() -> PullupLog {
        let log = PullupLog(now: { Date(timeIntervalSince1970: 1_800_000_000) }, store: store)
        log.open(for: TrainingSeat(instance: "test", reader: reader))
        return log
    }

    private func addSet(_ reps: Int, to log: PullupLog) {
        (0..<reps).forEach { _ in log.addRep() }
        log.finishSet()
    }

    private func autosave(_ log: PullupLog) async {
        await log.autosave(using: service, reader: reader)
    }

    @Test func everySetIsSavedAtOnce_AndFinishSendsNothingMore() async throws {
        let log = opened()
        addSet(5, to: log)
        await autosave(log)
        #expect(log.sync.isSaved(log.progress) && !log.isFinished)
        #expect(!store.hasDraft(kind: .pullups, instance: "test", reader: reader))
        addSet(4, to: log)
        log.stepWeight(by: 2.5)
        await autosave(log)
        await log.finish(using: service, reader: reader)

        #expect(log.isFinished && service.sends == [1, 3] && service.whole.isEmpty)
        let saved = try #require(service.saved[log.clientRequestId])
        #expect(saved.repetitions == 9 && saved.sets == 2 && saved.additionalWeightKg == 2.5)
        #expect(saved.startedAt == "2027-01-15T08:00:00Z" && saved.lastSetAt == saved.startedAt)
    }

    @Test func changesDuringASend_GoTogetherInTheNext() async {
        let log = opened()
        service.holds = true
        addSet(5, to: log)
        let first = Task { await autosave(log) }
        while service.sends.isEmpty { await Task.yield() }
        addSet(4, to: log)
        let second = Task { await autosave(log) }
        log.stepWeight(by: 2.5)
        let third = Task { await autosave(log) }
        await Task.yield()
        service.letGo()
        await first.value
        await second.value
        await third.value
        #expect(service.sends == [1, 3])
        #expect(log.sync.isSaved(log.progress) && store.unsentCount(instance: "test", reader: reader) == 0)
    }

    @Test func aSetThatWasNotSent_IsKept_AndGoesWithTheNextScreen() async {
        let log = opened()
        service.failure = APIError.status(500)
        addSet(5, to: log)
        await autosave(log)
        #expect(!log.sync.isSaved(log.progress) && log.notice == nil)

        let later = opened()
        #expect(later.sets == [5] && later.clientRequestId == log.clientRequestId)
        service.failure = nil
        await later.autosave(using: service, reader: reader)
        #expect(service.saved[log.clientRequestId]?.repetitions == 5)
        #expect(store.unsentCount(instance: "test", reader: reader) == 0)
    }

    /// With bad reception each try takes a minute, and Finish waits for all of them.
    @Test func afterAFailedSend_TheWaitingOnesTryOnce_AndFinishOnceMore() async {
        let log = opened()
        service.holds = true
        addSet(5, to: log)
        var sends = [Task { await autosave(log) }]
        while service.sends.isEmpty { await Task.yield() }
        for _ in 0..<4 {
            log.stepWeight(by: 2.5)
            sends.append(Task { await autosave(log) })
            await Task.yield()
        }
        service.failure = APIError.status(500)
        service.letGo()
        for send in sends { await send.value }
        #expect(service.sends == [1, 5])
        await log.finish(using: service, reader: reader)
        #expect(service.sends == [1, 5, 5] && !log.isFinished)
    }

    /// The instance refuses a session longer than a day: yesterday's sets must not end up in today's.
    @Test func aSetOfAnotherDay_StartsANewSession_AndTheEarlierOneIsSentToo() async {
        let clock = ClockBox(Date(timeIntervalSince1970: 1_800_000_000))
        func open() -> PullupLog {
            let log = PullupLog(now: { clock.now }, store: store)
            log.open(for: TrainingSeat(instance: "test", reader: reader))
            return log
        }
        service.failure = APIError.status(500)
        let monday = open()
        addSet(5, to: monday)
        clock.now.addTimeInterval(TrainingProgress.longestBreak)
        addSet(4, to: monday)
        #expect(monday.sets == [5, 4], "still the same session")
        await autosave(monday)

        clock.now.addTimeInterval(48 * 3600)
        let wednesday = open()
        #expect(wednesday.sets == [5, 4])
        addSet(3, to: wednesday)
        #expect(wednesday.sets == [3] && wednesday.clientRequestId != monday.clientRequestId && wednesday.notice != nil)
        #expect(store.unsentCount(instance: "test", reader: reader) == 2)
        service.failure = nil
        await autosave(wednesday)
        #expect(service.saved[monday.clientRequestId]?.repetitions == 9)
        #expect(service.saved[wednesday.clientRequestId]?.repetitions == 3)
        #expect(wednesday.sync.isSaved(wednesday.progress), "sending Monday's says nothing about today's")
        #expect(store.all(instance: "test").map(\.id) == [wednesday.clientRequestId], "only today's can go on")
    }

    /// Today's weight and edge are set before today's first set: they must not go onto yesterday's session.
    @Test func aWeightOrEdgeOfAnotherDay_LeavesTheEarlierSessionAsItWas() async {
        let clock = ClockBox(Date(timeIntervalSince1970: 1_800_000_000))
        let pullups = PullupLog(now: { clock.now }, store: store)
        addSet(5, to: pullups)
        await autosave(pullups)
        let hangboard = HangboardLog(now: { clock.now }, store: store)
        hangboard.start()
        clock.now.addTimeInterval(10)
        hangboard.stop()
        await hangboard.autosave(using: service, reader: reader)
        let (pulled, hung) = (pullups.clientRequestId, hangboard.clientRequestId)

        clock.now.addTimeInterval(24 * 3600)
        pullups.stepWeight(by: 2.5)
        await autosave(pullups)
        hangboard.stepEdge(by: -2)
        await hangboard.autosave(using: service, reader: reader)
        #expect(pullups.sets.isEmpty && hangboard.sets.isEmpty && pullups.notice != nil && hangboard.notice != nil)

        addSet(3, to: pullups)
        await autosave(pullups)
        hangboard.start()
        clock.now.addTimeInterval(7)
        hangboard.stop()
        await hangboard.autosave(using: service, reader: reader)
        #expect(service.saved[pulled]?.revision == 1 && service.saved[pulled]?.additionalWeightKg == 0)
        #expect(service.saved[pullups.clientRequestId]?.additionalWeightKg == 2.5)
        #expect(service.saved[pullups.clientRequestId]?.repetitions == 3)
        #expect(service.saved[hung]?.revision == 1 && service.saved[hung]?.edgeSizeMm == 20)
        #expect(service.saved[hangboard.clientRequestId]?.edgeSizeMm == 18)
        #expect(service.saved.count == 4)
    }

    @Test func discardDeletesWhatWasSaved_AlsoWhenTheInstanceHearsOfItLater() async {
        let log = opened()
        addSet(5, to: log)
        await autosave(log)
        let key = log.clientRequestId
        service.failure = APIError.status(500)
        log.discard(instance: "test")
        await log.sendThrownAway(using: service, reader: reader)
        #expect(service.saved[key] != nil && log.sets.isEmpty)
        #expect(!store.hasDraft(kind: .pullups, instance: "test", reader: reader))
        #expect(store.unsentCount(instance: "test", reader: reader) == 0)

        let later = opened()
        #expect(later.sets.isEmpty)
        service.failure = nil
        await later.sendThrownAway(using: service, reader: reader)
        #expect(service.saved[key] == nil && service.gone == [key] && store.all(instance: "test").isEmpty)
    }

    @Test func discardDuringASend_LeavesNothing_AndTheNextSetIsANewSession() async {
        let log = opened()
        service.holds = true
        addSet(5, to: log)
        let key = log.clientRequestId
        let send = Task { await autosave(log) }
        while service.sends.isEmpty { await Task.yield() }
        log.discard(instance: "test")
        await log.sendThrownAway(using: service, reader: reader)
        service.letGo()
        await send.value
        #expect(service.saved.isEmpty && service.gone == [key] && store.all(instance: "test").isEmpty)

        addSet(3, to: log)
        await autosave(log)
        #expect(log.clientRequestId != key && service.saved[log.clientRequestId]?.repetitions == 3)
    }

    @Test func anInstanceWithoutTheRoute_GetsTheWholeSessionAtFinish() async {
        let log = opened()
        service.failure = APIError.status(404)
        addSet(5, to: log)
        await autosave(log)
        #expect(log.sync.savesWhole && store.hasDraft(kind: .pullups, instance: "test", reader: reader))
        addSet(4, to: log)
        await autosave(log)
        await log.finish(using: service, reader: reader)
        #expect(log.isFinished && service.sends == [1] && service.whole == [log.clientRequestId])
        #expect(store.all(instance: "test").isEmpty)
    }

    /// The instance would answer a whole session with the part it has, and the last set would be lost.
    @Test func aSessionSavedInPart_IsNeverSentWhole() async {
        let log = opened()
        addSet(5, to: log)
        await autosave(log)
        addSet(4, to: log)
        service.failure = APIError.status(404)
        await log.finish(using: service, reader: reader)
        #expect(!log.isFinished && service.whole.isEmpty && log.notice != nil)

        // Also after the app was closed.
        let later = opened()
        #expect(later.sets == [5, 4])
        await later.finish(using: service, reader: reader)
        #expect(!later.isFinished && service.whole.isEmpty)
    }

    @Test func deletingTheSessionInTheHistory_DropsItsUnsentSet() async throws {
        let log = opened()
        addSet(5, to: log)
        await autosave(log)
        service.failure = APIError.status(500)
        addSet(4, to: log)
        await autosave(log)
        service.failure = nil
        let id = try #require(service.ids[log.clientRequestId])
        await ActivityDetailViewModel().deleteTraining(.pullups, id: id, of: UUID(), from: service, drafts: store)
        #expect(store.all(instance: "test").isEmpty)
    }

    /// Kept by an older version of the app: no revision, no times.
    @Test func aDraftOfAnOlderVersion_GoesOnUnderItsKey() async throws {
        let key = UUID()
        let payload = Data(#"{"weight":0,"sets":[6],"clientRequestId":"\#(key.uuidString)"}"#.utf8)
        let old = try JSONDecoder().decode(PullupDraft.self, from: payload)
        store.save(old, instance: "test", reader: reader)
        let log = opened()
        await autosave(log)
        let saved = try #require(service.saved[key])
        #expect(saved.revision == 1 && saved.repetitions == 6 && saved.startedAt == nil)
    }

    @Test func aHangboardSessionSendsItsEdgeAndTime() async throws {
        var time = Date(timeIntervalSince1970: 1_800_000_000)
        let clock = ClockBox(time)
        let log = HangboardLog(now: { clock.now }, store: store)
        log.open(for: TrainingSeat(instance: "test", reader: reader))
        log.start()
        time.addTimeInterval(12.5)
        clock.now = time
        log.stop()
        log.stepEdge(by: -2)
        await log.autosave(using: service, reader: reader)
        let saved = try #require(service.saved[log.clientRequestId])
        #expect(saved.edgeSizeMm == 18 && saved.durationSeconds == 12.5 && saved.sets == 1 && saved.repetitions == nil)
    }

    private final class ClockBox: @unchecked Sendable {
        var now: Date
        init(_ now: Date) { self.now = now }
    }
}
