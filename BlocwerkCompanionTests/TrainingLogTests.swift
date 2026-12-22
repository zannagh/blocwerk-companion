import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct TrainingLogTests {
    private let reader = MarkReader(accountId: UUID(), keyTag: "a")

    private func store() -> TrainingDraftStore {
        TrainingDraftStore(defaults: UserDefaults(suiteName: "training-tests-\(UUID().uuidString)") ?? .standard)
    }

    private final class Clock: Sendable {
        private let time = Mutex(Date(timeIntervalSince1970: 1_000))
        var now: Date { time.withLock { $0 } }
        func advance(_ seconds: TimeInterval) { time.withLock { $0 = $0.addingTimeInterval(seconds) } }
    }

    private final class RecordingService: ActivityService, @unchecked Sendable {
        let fixture = FixtureActivityService()
        let hangboard = Mutex<[SaveHangboardRequest]>([])
        let pullups = Mutex<[SavePullupRequest]>([])
        var failing = false
        var failure: any Error = APIError.status(500)
        var cacheIdentity: String { "test" }
        func progression() async throws -> Progression { try await fixture.progression() }
        func activities() async throws -> [ActivitySummary] { try await fixture.activities() }
        func activity(_ id: UUID) async throws -> ActivityDetail? { try await fixture.activity(id) }
        func grid() async throws -> [DayActivity] { try await fixture.grid() }
        func activeSession() async throws -> ClimbingSession? { nil }
        func startSession(wallId: UUID) async throws -> ClimbingSession { try await fixture.startSession(wallId: wallId) }
        func endSession() async throws {}
        func walls() async throws -> [MeWall] { [] }
        func saveHangboard(_ request: SaveHangboardRequest) async throws {
            if failing { throw failure }
            hangboard.withLock { $0.append(request) }
        }
        func savePullups(_ request: SavePullupRequest) async throws {
            if failing { throw failure }
            pullups.withLock { $0.append(request) }
        }
        func deleteHangboard(_ id: UUID) async throws {}
        func deletePullups(_ id: UUID) async throws {}
    }

    @Test func hangboardTimesSetsAndSendsTheTotal() async {
        let clock = Clock()
        let log = HangboardLog(now: { clock.now }, store: store())
        let service = RecordingService()
        log.stepEdge(by: -2)
        log.stepWeight(by: 2.5)
        log.start()
        #expect(log.isRunning)
        clock.advance(10.5)
        #expect(log.elapsed(at: clock.now) == 10.5)
        log.stop()
        log.start()
        clock.advance(20)
        log.stop()
        await log.finish(using: service, reader: reader)
        #expect(log.isFinished)
        #expect(service.hangboard.withLock { $0 } == [
            SaveHangboardRequest(
                edgeSizeMm: 18, additionalWeightKg: 2.5, durationSeconds: 30.5, sets: 2, clientRequestId: log.clientRequestId),
        ])
    }

    @Test func theEdgeAndWeightStopAtTheirFloors() {
        let log = HangboardLog(store: store())
        log.stepEdge(by: -100)
        log.stepWeight(by: -5)
        #expect(log.edgeSize == 6)
        #expect(log.weight == 0)
    }

    @Test func nothingIsSavedWithoutASet() async {
        let log = HangboardLog(store: store())
        let service = RecordingService()
        await log.finish(using: service, reader: reader)
        #expect(!log.isFinished)
        #expect(service.hangboard.withLock { $0 }.isEmpty)
    }

    @Test func discardClearsTheSets() {
        let clock = Clock()
        let log = HangboardLog(now: { clock.now }, store: store())
        log.start()
        clock.advance(5)
        log.stop()
        log.discard()
        #expect(log.sets.isEmpty)
        #expect(!log.isRunning)
    }

    @Test func pullupsCountRepsPerSetAndSendTheTotals() async {
        let log = PullupLog(store: store())
        let service = RecordingService()
        (0..<8).forEach { _ in log.addRep() }
        log.undoRep()
        log.finishSet()
        (0..<5).forEach { _ in log.addRep() }
        log.finishSet()
        log.finishSet()  // nothing counted: ignored
        log.stepWeight(by: 5)
        #expect(log.sets == [7, 5])
        await log.finish(using: service, reader: reader)
        #expect(log.isFinished)
        #expect(service.pullups.withLock { $0 } == [
            SavePullupRequest(repetitions: 12, additionalWeightKg: 5, sets: 2, clientRequestId: log.clientRequestId),
        ])
    }

    @Test func aFailedSaveKeepsTheSessionAndSaysSo() async {
        let log = PullupLog(store: store())
        let service = RecordingService()
        service.failing = true
        log.addRep()
        log.finishSet()
        await log.finish(using: service, reader: reader)
        #expect(!log.isFinished)
        #expect(log.sets == [1])
        #expect(log.notice == "Could not save the session. Your sets are kept; check your connection and try again.")
    }

    @Test func aRetryReusesTheRequestIdSoItCannotSaveTwice() async {
        let log = PullupLog(store: store())
        let service = RecordingService()
        log.addRep()
        log.finishSet()
        service.failing = true
        await log.finish(using: service, reader: reader)
        let first = log.clientRequestId
        service.failing = false
        await log.finish(using: service, reader: reader)
        #expect(service.pullups.withLock { $0.map(\.clientRequestId) } == [first])
    }

    @Test func aSignedOutSaveKeepsTheSetsForTheNextSignIn() async {
        let drafts = store()
        let service = RecordingService()
        service.failing = true
        service.failure = APIError.unauthorized
        let log = HangboardLog(store: drafts)
        log.start()
        log.stop()
        await log.finish(using: service, reader: reader)
        #expect(log.notice == "You were signed out. Your sets are kept: sign in and save again.")
        #expect(drafts.hasDraft(kind: .hangboard, instance: "test", reader: reader))

        let later = HangboardLog(store: drafts)
        later.open(for: TrainingSeat(instance: "test", reader: reader))
        #expect(later.sets.count == 1)
        #expect(later.clientRequestId == log.clientRequestId)
        #expect(later.notice == "Restored your unsent session.")
        service.failing = false
        await later.finish(using: service, reader: reader)
        #expect(!drafts.hasDraft(kind: .hangboard, instance: "test", reader: reader))
    }

    @Test func aDraftBelongsToItsInstance() async {
        let drafts = store()
        let service = RecordingService()
        service.failing = true
        let log = PullupLog(store: drafts)
        log.addRep()
        log.finishSet()
        await log.finish(using: service, reader: reader)
        let other = PullupLog(store: drafts)
        other.open(for: TrainingSeat(instance: "another", reader: reader))
        #expect(other.sets.isEmpty)
        log.discard(instance: "test")
        #expect(!drafts.hasDraft(kind: .pullups, instance: "test", reader: reader))
    }
}
