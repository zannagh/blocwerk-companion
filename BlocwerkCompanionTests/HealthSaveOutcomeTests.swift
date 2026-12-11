import Foundation
import Testing
@testable import Blocwerk

/// Every recent session says what became of it, so none stays out of Health without a word.
struct HealthSaveOutcomeTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func outcome(_ id: UUID) -> HealthSaveOutcome? {
        world.saver.outcome(of: id, world.service)
    }

    @Test func aWrittenSession_isSaved() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        #expect(outcome(climb.id) == .saved)
        #expect(world.saver.lastRun(world.service).problem == nil)
    }

    @Test func aFreshSession_waitsForAWatchWorkout() async throws {
        try world.switchOn()
        let climb = world.climb(HealthSaveWorld.session(from: 60, to: 5))
        try await world.saver.run(world.service)
        #expect(outcome(climb.id) == .waiting(HealthTestData.ago(5).addingTimeInterval(HealthSavePlan.patience)))
        #expect(store.saves.isEmpty)
    }

    @Test func aSessionNotEndedHere_saysSo_andIsNotWritten() async throws {
        try world.switchOn()
        let climb = HealthSaveWorld.session()
        world.service.list = [climb]
        try await world.saver.run(world.service)
        #expect(outcome(climb.id) == .notSaved(.notEndedHere))
        #expect(outcome(climb.id)?.isProblem == false)
        #expect(store.saves.isEmpty)
    }

    @Test func withoutOtherWorkoutsInHealth_nothingIsWritten_andTheSessionSaysWhy() async throws {
        store.others = []
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        #expect(store.saves.isEmpty)
        #expect(outcome(climb.id) == .notSaved(.cantSeeOthers))
        #expect(try await world.saver.status(world.service) == .seesNoOthers)
    }

    @Test func aWatchWorkout_isTheReason() async throws {
        try world.switchOn()
        let climb = world.climb()
        world.watch(from: 110, to: 30)
        try await world.saver.run(world.service)
        #expect(outcome(climb.id) == .notSaved(.otherWorkout))
    }

    @Test func aFailedSave_keepsHealthsError() async throws {
        try world.switchOn()
        let climb = world.climb()
        store.failsSaving = true
        await #expect(throws: (any Error).self) { try await world.saver.run(world.service) }
        guard case .failed(let text) = outcome(climb.id) else {
            Issue.record("Expected a failed outcome, got \(String(describing: outcome(climb.id)))")
            return
        }
        #expect(!text.isEmpty)
        #expect(world.saver.lastRun(world.service).problem == text)
    }

    @Test func aFailedCleanUp_doesNotKeepAnotherSessionOutOfHealth() async throws {
        try world.switchOn()
        let earlier = HealthSaveWorld.session(from: 300, to: 240)
        world.climb(earlier)
        try await world.saver.run(world.service)
        // A Watch workout now covers the earlier one, but deleting it fails.
        world.watch(from: 310, to: 230)
        store.failsDeletingSync = world.sync(earlier.id)
        let later = HealthSaveWorld.session(from: 100, to: 40)
        world.climbs([earlier, later])

        await #expect(throws: (any Error).self) { try await world.saver.run(world.service) }
        #expect(store.own.contains { $0.sync == world.sync(later.id) })
        #expect(outcome(later.id) == .saved)
        #expect(try world.status(of: earlier.id) == .removed)
        #expect(world.saver.lastRun(world.service).problem != nil)
    }

    @Test func aSessionNotedWithoutItsActivity_whoseFirstItemCameBeforeStart_isWritten() async throws {
        try world.switchOn()
        // Logged 20 minutes before Start; the session's times cover the activity from then on.
        let climb = HealthSaveWorld.session(from: 100, to: 40, firstItem: 120)
        world.service.list = [climb]
        try world.saver.noteEnded(HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40)), world.service)
        try await world.saver.run(world.service)
        #expect(store.saves.count == 1)
        #expect(outcome(climb.id) == .saved)
    }

    @Test func switchedOff_showsNothing() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        try await world.saver.switchOff(world.service)
        #expect(outcome(climb.id) == nil)
        #expect(world.saver.lastRun(world.service).entries.isEmpty)
    }

    @Test func writingWithdrawn_forgetsWhatTheLastRunSaid() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        #expect(outcome(climb.id) == .saved)

        store.maySave = false
        try await world.saver.run(world.service)
        #expect(outcome(climb.id) == nil)
        #expect(world.saver.lastRun(world.service).entries.isEmpty)
    }

    @Test func theFileOfAnOlderBuild_isStillRead() throws {
        let json = Data(#"{"isOn":true,"hasNoOtherWorkouts":false,"records":[],"ended":[]}"#.utf8)
        let state = try JSONDecoder().decode(HealthSaveState.self, from: json)
        #expect(state.isOn && state.outcomes == nil && state.problem == nil)
    }
}
