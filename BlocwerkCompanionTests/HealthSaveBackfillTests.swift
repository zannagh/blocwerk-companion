import Foundation
import Testing
@testable import Blocwerk

/// Past workouts written again with their energy: once, by replacing the workout, never touching another source's; and
/// one session again on demand from its page.
struct HealthSaveBackfillTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func kcal(_ attempts: Int) -> Double {
        ClimbingEnergyEstimate.kilocalories(attempts: attempts, session: 3_600, kilograms: 70)
    }

    /// Written while energy could not be, as by a build before energy was estimated.
    @discardableResult
    private func writtenWithoutEnergy() async throws -> HealthSyncActivity {
        try world.switchOn()
        let climb = world.climb()
        store.maySaveEnergy = false
        try await world.saver.run(world.service)
        store.maySaveEnergy = true
        return climb
    }

    @Test(arguments: [true, false])
    func aPastWorkout_isReplacedOnce_byOneWithItsEnergy(healthReplaces: Bool) async throws {
        store.replacesOlder = healthReplaces
        let climb = try await writtenWithoutEnergy()
        #expect(store.energy.isEmpty)

        try await world.saver.run(world.service)
        try await world.saver.run(world.service)

        #expect(store.saves.count == 2 && store.own.count == 1)
        let version = try #require(store.own.first?.version)
        #expect(version > 1)
        #expect(store.energy.map(\.version) == [version] && store.energy.map(\.kilocalories) == [kcal(3)])
        #expect(world.saver.energy(of: climb.id, world.service) == Int(kcal(3).rounded()))
        #expect(try world.memory.read(world.service.partition).energyBackfilled == true)
    }

    @Test func whileEnergyMayNotBeWritten_nothingIsBackfilled_andItWaitsForIt() async throws {
        try await writtenWithoutEnergy()
        store.maySaveEnergy = false

        try await world.saver.run(world.service)

        #expect(store.saves.count == 1 && store.energy.isEmpty)
        #expect(try world.memory.read(world.service.partition).energyBackfilled == nil)
        store.maySaveEnergy = true
        try await world.saver.run(world.service)
        #expect(store.saves.count == 2 && store.energy.count == 1)
    }

    /// A Watch workout during the session (a walk on the way, so the climb is still written) is never written again or
    /// removed, while the session's own workout beside it is.
    @Test func otherSourcesWorkouts_areLeftAlone() async throws {
        world.watch(from: 90, to: 60, climbing: false)
        let before = store.others
        let climb = try await writtenWithoutEnergy()

        try await world.saver.run(world.service)

        #expect(store.others == before)
        #expect(store.saves.count == 2 && store.saves.allSatisfy { $0.sync == world.sync(climb.id) })
        #expect(store.own.count == 1 && store.energy.count == 1)
    }

    @Test func aWorkoutWrittenAfterTheBackfill_withoutEnergy_isNotWrittenAgain() async throws {
        try world.switchOn()
        try await world.saver.run(world.service)
        #expect(try world.memory.read(world.service.partition).energyBackfilled == true)
        world.climb()
        store.maySaveEnergy = false
        try await world.saver.run(world.service)
        store.maySaveEnergy = true

        try await world.saver.run(world.service)

        #expect(store.saves.count == 1)
    }

    @Test func theAttemptsFromThePage_writeTheSessionAgain_withThem() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        #expect(world.saver.offersAttempts(of: climb.id, world.service))

        try await world.saver.rewrite(climb.id, attempts: 30, world.service)
        try await world.saver.run(world.service)
        try await world.saver.run(world.service)

        #expect(store.saves.count == 2 && store.own.count == 1)
        #expect(store.energy.count == 1 && store.energy.map(\.kilocalories) == [kcal(30)])
        #expect(world.saver.counted(climb.id, world.service) == 30)
    }

    @Test func aSessionNotSavedHere_isNotOffered_andItsCountWritesNothing() async throws {
        try world.switchOn()
        let climb = HealthSaveWorld.session()
        world.service.list = [climb]

        #expect(!world.saver.offersAttempts(of: climb.id, world.service))
        try await world.saver.rewrite(climb.id, attempts: 30, world.service)
        try await world.saver.run(world.service)

        #expect(store.saves.isEmpty)
    }

    @Test func energyNotAllowed_thePageOffersNoAttempts() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        store.maySaveEnergy = false
        #expect(!world.saver.offersAttempts(of: climb.id, world.service))
    }
}
