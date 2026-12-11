import Foundation
import Testing
@testable import Blocwerk

/// The backfill over several runs: in batches, after a reinstall, around sessions not over yet, after a failure, and
/// with a count given while a run is writing.
struct HealthSaveBackfillRunTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func kcal(_ attempts: Int, minutes: Double = 60) -> Double {
        ClimbingEnergyEstimate.kilocalories(attempts: attempts, session: minutes * 60, kilograms: 70)
    }

    private func backfilled(_ world: HealthSaveWorld) throws -> Bool? {
        try world.memory.read(world.service.partition).energyBackfilled
    }

    /// `count` half-hour sessions apart from each other, written while energy could not be.
    @discardableResult
    private func writtenWithoutEnergy(_ count: Int = 1) async throws -> [HealthSyncActivity] {
        try world.switchOn()
        let climbs = (0..<count).map { HealthSaveWorld.session(from: 50 + Double($0) * 40, to: 20 + Double($0) * 40) }
        world.climbs(climbs)
        store.maySaveEnergy = false
        try await world.saver.run(world.service)
        store.maySaveEnergy = true
        #expect(store.saves.count == count && store.energy.isEmpty)
        return climbs
    }

    @Test func manyPastWorkouts_areWrittenInBatches_readingTheWeightOncePerRun() async throws {
        let count = HealthSaver.backfillBatch + 5
        try await writtenWithoutEnergy(count)

        let reads = store.weightReads
        try await world.saver.run(world.service)

        #expect(store.saves.count == count + HealthSaver.backfillBatch)
        #expect(store.weightReads == reads + 1)
        #expect(try backfilled(world) == nil)

        try await world.saver.run(world.service)
        try await world.saver.run(world.service)

        #expect(store.saves.count == 2 * count && store.own.count == count && store.energy.count == count)
        #expect(Set(store.energy.map(\.kilocalories)) == [kcal(3, minutes: 30)])
        #expect(try backfilled(world) == true)
    }

    /// The memory is kept out of backups: a reinstalled iPhone first notes its own workouts again, then writes them.
    @Test func afterAReinstall_theWorkoutsAreNotedFirst_thenWrittenWithTheirEnergy() async throws {
        let climb = try #require(try await writtenWithoutEnergy().first)
        let phone = HealthSaveWorld(besides: world, reinstalled: true)
        try phone.switchOn()

        try await phone.saver.run(phone.service)

        #expect(store.energy.isEmpty)
        #expect(try backfilled(phone) == nil)
        #expect(try phone.memory.read(phone.service.partition).records[climb.id]?.status == .saved)

        try await phone.saver.run(phone.service)

        #expect(store.own.count == 1 && store.energy.map(\.kilocalories) == [kcal(3, minutes: 30)])
        #expect(try backfilled(phone) == true)
    }

    /// A session taken up again is not over: the backfill is not done until it is.
    @Test func aSessionNotOverYet_keepsTheBackfillOpen_untilItIs() async throws {
        let climb = try #require(try await writtenWithoutEnergy().first)
        world.service.openStart = climb.start

        try await world.saver.run(world.service)

        #expect(store.saves.count == 1)
        #expect(try backfilled(world) == nil)

        world.service.openStart = nil
        try await world.saver.run(world.service)
        try await world.saver.run(world.service)

        #expect(store.saves.count == 2 && store.energy.count == 1)
        #expect(try backfilled(world) == true)
    }

    @Test func aWriteFailingPartway_isDoneOnTheNextRun() async throws {
        try await writtenWithoutEnergy(3)
        store.savesLeft = 1

        await #expect(throws: (any Error).self) { try await world.saver.run(world.service) }

        #expect(store.saves.count == 4 && store.energy.count == 1)
        #expect(try backfilled(world) == true)

        store.savesLeft = nil
        try await world.saver.run(world.service)
        try await world.saver.run(world.service)

        #expect(store.saves.count == 6 && store.own.count == 3 && store.energy.count == 3)
    }

    /// The page's count, given while a run writes the same session, waits for it and is written on the next run.
    @Test func aCountGivenWhileARunWrites_isWrittenOnTheNextRun() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        try await world.saver.rewrite(climb.id, attempts: 10, world.service)
        let (saver, service) = (world.saver, world.service)
        let given = FakeTaskBox()
        store.duringSave = { given.task = Task { try await saver.rewrite(climb.id, attempts: 30, service) } }

        try await world.saver.run(world.service)
        store.duringSave = nil
        try await given.task?.value
        #expect(store.energy.map(\.kilocalories) == [kcal(10)])

        try await world.saver.run(world.service)
        try await world.saver.run(world.service)

        #expect(store.own.count == 1 && store.energy.map(\.kilocalories) == [kcal(30)])
        let version = try #require(store.own.first?.version)
        #expect(try world.memory.read(world.service.partition).records[climb.id]?.version == version)
    }

    /// Only the iPhone whose mark the workout carries offers its attempts or writes it again.
    @Test func anotherDevicesWorkout_isNotOffered_andItsCountWritesNothing() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        let second = HealthSaveWorld(besides: world)
        try second.switchOn()
        second.ended(climb)
        let record = try #require(try world.memory.read(world.service.partition).records[climb.id])
        try second.memory.update(second.service.partition) { $0.records[climb.id] = record }

        #expect(world.saver.offersAttempts(of: climb.id, world.service))
        #expect(!second.saver.offersAttempts(of: climb.id, second.service))
        try await second.saver.rewrite(climb.id, attempts: 30, second.service)
        try await second.saver.run(second.service)

        #expect(store.saves.count == 1)
    }

    /// A session whose end was noted before the instance said which activity it became: its page finds the count given
    /// as it ended, as the estimate does.
    @Test func theCountGivenAsItEnded_isFoundByThePage_withoutTheActivityNoted() async throws {
        try world.switchOn()
        let climb = HealthSaveWorld.session()
        world.service.list = [climb]
        let ended = HealthEndedSession(start: climb.startedAt, end: climb.lastEventAt)
        try world.saver.noteEnded(ended, world.service)
        try await world.saver.noteAttempts(30, of: ended, world.service).value
        #expect(world.saver.counted(climb.id, world.service) == nil)

        try await world.saver.run(world.service)

        #expect(store.energy.map(\.kilocalories) == [kcal(30)])
        #expect(world.saver.counted(climb.id, world.service) == 30)
        #expect(world.saver.offersAttempts(of: climb.id, world.service))
    }
}
