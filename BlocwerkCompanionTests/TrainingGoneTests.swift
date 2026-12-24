import Foundation
import Testing
@testable import Blocwerk

/// A session deleted on the website or another device while it goes on here: the next set begins a new one.
@MainActor
struct TrainingGoneTests {
    private let reader = MarkReader(accountId: UUID(), keyTag: "a")
    private let service = SetBySetService()
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let store = TrainingDraftStore(
        defaults: UserDefaults(suiteName: "training-gone-\(UUID().uuidString)") ?? .standard)

    private func pullups(after seconds: TimeInterval = 0) -> PullupLog {
        let time = start.addingTimeInterval(seconds)
        let log = PullupLog(now: { time }, store: store)
        log.open(for: TrainingSeat(instance: "test", reader: reader))
        return log
    }

    private func addSet(_ reps: Int, to log: PullupLog) async {
        (0..<reps).forEach { _ in log.addRep() }
        log.finishSet()
        await log.autosave(using: service, reader: reader)
    }

    private func refused() -> [StoredTrainingDraft] {
        store.refused(instance: "test", reader: reader)
    }

    /// Two sets here, and the session was deleted elsewhere between them.
    private func deletedBetweenTwoSets() async throws -> (PullupLog, UUID) {
        let log = pullups()
        await addSet(5, to: log)
        let key = log.clientRequestId
        try await service.throwAwayTraining(.pullups, key: key)
        await addSet(4, to: log)
        #expect(log.sets == [5, 4] && log.sync.refusal(of: log.progress)?.isGone == true)
        return (log, key)
    }

    @Test func theNextSet_BeginsANewSession_AndTheEarlierSetsAreKept() async throws {
        let (log, key) = try await deletedBetweenTwoSets()
        await addSet(3, to: log)
        #expect(log.sets == [3] && log.clientRequestId != key)
        #expect(log.notice?.contains("deleted elsewhere") == true)
        #expect(service.saved.count == 1 && service.saved[log.clientRequestId]?.repetitions == 3)
        let kept = try #require(refused().first)
        #expect(refused().count == 1 && kept.id == key && kept.gone == true && kept.session?.soFar.repetitions == 9)

        await addSet(2, to: log)
        #expect(log.sets == [3, 2] && service.saved[log.clientRequestId]?.repetitions == 5)
    }

    @Test func anotherWeight_BeginsANewSessionToo() async throws {
        let (log, key) = try await deletedBetweenTwoSets()
        log.stepWeight(by: 2.5)
        #expect(log.sets.isEmpty && log.weight == 2.5 && refused().first?.id == key)
    }

    @Test func itDoesNotComeBackToTheScreen() async throws {
        let (_, key) = try await deletedBetweenTwoSets()
        #expect(pullups(after: 60).sets.isEmpty)
        #expect(refused().map(\.id) == [key])
    }

    /// The answer to the first set comes after the second one was finished.
    @Test func aSetFinishedBeforeTheAnswer_StaysWithTheDeletedSession() async throws {
        let log = pullups()
        let key = log.clientRequestId
        try await service.throwAwayTraining(.pullups, key: key)
        service.holds = true
        let first = Task { await addSet(5, to: log) }
        while service.sends.isEmpty { await Task.yield() }
        let second = Task { await addSet(4, to: log) }
        while log.sets.count < 2 { await Task.yield() }
        service.letGo()
        await first.value
        await second.value
        #expect(log.sets == [5, 4] && refused().first?.session?.soFar.repetitions == 9)
        await addSet(3, to: log)
        #expect(log.sets == [3] && service.saved[log.clientRequestId]?.repetitions == 3 && service.saved[key] == nil)
    }

    @Test func aHangboardSession_BeginsAnewToo() async throws {
        let time = start
        let log = HangboardLog(now: { time }, store: store)
        log.open(for: TrainingSeat(instance: "test", reader: reader))
        func hang() async {
            log.start()
            log.stop()
            await log.autosave(using: service, reader: reader)
        }
        await hang()
        let key = log.clientRequestId
        try await service.throwAwayTraining(.hangboard, key: key)
        await hang()
        await hang()
        #expect(log.sets.count == 1 && log.clientRequestId != key && service.saved[log.clientRequestId]?.sets == 1)
        #expect(refused().map(\.id) == [key])
    }
}
