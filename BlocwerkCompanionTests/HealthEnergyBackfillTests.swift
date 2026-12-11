import Foundation
import Testing
@testable import Blocwerk

/// Which past workouts are written again with their energy: only this iPhone's own, saved without energy, with attempts
/// to estimate from, and only once.
struct HealthEnergyBackfillTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    /// Written while energy could not be, as by a build before energy was estimated.
    @discardableResult
    private func writtenWithoutEnergy(_ climb: HealthSyncActivity = HealthSaveWorld.session()) async throws -> HealthSyncActivity {
        try world.switchOn()
        world.climb(climb)
        store.maySaveEnergy = false
        try await world.saver.run(world.service)
        store.maySaveEnergy = true
        return climb
    }

    private func due(in world: HealthSaveWorld) async throws -> [UUID] {
        let state = try world.memory.read(world.service.partition)
        let run = try await HealthSaveRun.load(
            world.service, world.store, since: try #require(state.since), state: state, now: HealthTestData.now,
            device: world.device)
        return HealthEnergyBackfill.due(state, run)
    }

    @Test func aWorkoutSavedWithoutEnergy_withLoggedAttempts_isDue() async throws {
        let climb = try await writtenWithoutEnergy()
        #expect(try await due(in: world) == [climb.id])
    }

    @Test func aWorkoutWithItsEnergy_isNotDue() async throws {
        try world.switchOn()
        world.climb()
        try await world.saver.run(world.service)
        #expect(try await due(in: world).isEmpty)
    }

    @Test func aSessionWithoutAttempts_isNotDue() async throws {
        try await writtenWithoutEnergy(HealthSaveWorld.session(boulders: 0))
        #expect(try await due(in: world).isEmpty)
    }

    /// A copy of a workout the climber deleted, left by a cut-off removal, goes; it is never written again.
    @Test func aWorkoutTheClimberDeleted_isNotDue() async throws {
        let climb = try await writtenWithoutEnergy()
        try world.memory.update(world.service.partition) { $0.records[climb.id]?.status = .deletedByUser }
        #expect(try await due(in: world).isEmpty)
    }

    @Test func onceDone_nothingIsDueAgain() async throws {
        try await writtenWithoutEnergy()
        try world.memory.update(world.service.partition) { $0.energyBackfilled = true }
        #expect(try await due(in: world).isEmpty)
    }

    /// The same session noted as ended by a second iPhone, whose memory even says saved: the workout is the first one's.
    @Test func anotherDevicesWorkout_isNotDue() async throws {
        let climb = try await writtenWithoutEnergy()
        let second = HealthSaveWorld(besides: world)
        try second.switchOn()
        second.ended(climb)
        let record = try #require(try world.memory.read(world.service.partition).records[climb.id])
        try second.memory.update(second.service.partition) { $0.records[climb.id] = record }
        #expect(try await due(in: second).isEmpty)
    }

    /// An unmarked workout of an older build counts only for the iPhone that ended its session.
    @Test func anUnmarkedWorkout_isDueOnlyWhereItsSessionEnded() async throws {
        let climb = try await writtenWithoutEnergy()
        for index in store.own.indices {
            store.own[index].device = nil
        }
        #expect(try await due(in: world) == [climb.id])
        try world.memory.update(world.service.partition) { $0.ended = [] }
        #expect(try await due(in: world).isEmpty)
    }
}
