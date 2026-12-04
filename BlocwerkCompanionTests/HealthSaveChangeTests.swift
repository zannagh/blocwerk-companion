import Foundation
import Testing
@testable import Blocwerk

/// Edits, deletions and Watch workouts that arrive late.
struct HealthSaveChangeTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func written(effort: Int? = nil) async throws -> HealthSyncActivity {
        try world.switchOn()
        let climb = world.climb(HealthSaveWorld.session(effort: effort))
        try await world.saver.run(world.service)
        #expect(store.own.count == 1)
        return climb
    }

    @Test(arguments: [true, false])
    func aChangedLength_replacesWithAHigherVersion_andKeepsTheEffort(healthReplaces: Bool) async throws {
        store.replacesOlder = healthReplaces
        let climb = try await written(effort: 6)
        world.climb(HealthSaveWorld.session(climb.id, revision: 1, typed: 30, effort: 6))

        try await world.saver.run(world.service)

        #expect(store.own.count == 1)
        #expect(store.own.first?.version == 2 && store.own.first?.effort == 6)
        #expect(store.own.first?.end == HealthTestData.ago(70))
    }

    @Test func anotherRevisionWithTheSameTimes_writesNothing() async throws {
        let climb = try await written()
        world.climb(HealthSaveWorld.session(climb.id, revision: 9))
        try await world.saver.run(world.service)
        #expect(store.saves.count == 1)
    }

    @Test func theRating_isAddedChangedAndRemoved() async throws {
        let climb = try await written()
        for effort in [4, 8, nil] {
            world.climb(HealthSaveWorld.session(climb.id, effort: effort))
            try await world.saver.run(world.service)
            #expect(store.own.map(\.effort) == [effort])
        }
        #expect(store.efforts == [4, 8, nil] && store.saves.count == 1)
    }

    @Test func aWatchWorkoutThatArrivesLater_removesOurs_andItComesBackWithoutIt() async throws {
        let climb = try await written()
        world.watch(from: 110, to: 30)
        try await world.saver.run(world.service)
        #expect(store.own.isEmpty)
        #expect(try world.status(of: climb.id) == .removed)

        store.others.removeLast()
        try await world.saver.run(world.service)
        #expect(store.own.count == 1 && store.own.first?.version == 2)
    }

    @Test func timesThatNowComeFromHealth_removeOurs() async throws {
        let climb = try await written()
        world.climb(HealthSaveWorld.session(climb.id, revision: 2, source: "Health"))
        try await world.saver.run(world.service)
        #expect(store.own.isEmpty)
    }

    @Test func aSessionExtendedByAnOpenOne_staysAsItIs() async throws {
        let climb = try await written()
        world.service.openStart = climb.lastEventAt
        try await world.saver.run(world.service)
        #expect(store.own.count == 1 && store.saves.count == 1)
    }

    @Test func aDeletedActivity_removesOurs_butOnlyOnceTheInstanceSaysSo() async throws {
        let climb = try await written()
        world.service.list = []
        world.service.unlisted = [climb.id]
        try await world.saver.run(world.service)
        #expect(store.own.count == 1)

        world.service.unlisted = []
        try await world.saver.run(world.service)
        #expect(store.own.isEmpty)
    }

    @Test func anotherAccountsWorkout_isLeftAlone() async throws {
        try world.switchOn()
        let theirs = HealthOwnWorkout(
            id: UUID(), sync: HealthSyncID(instance: "here", activity: UUID()), version: 1,
            start: HealthTestData.ago(100), end: HealthTestData.ago(40))
        store.own = [theirs]
        try await world.saver.run(world.service)
        #expect(store.own == [theirs])
    }

    @Test func deletedInHealthByTheClimber_isNeverWrittenAgain() async throws {
        let climb = try await written()
        store.own = []
        try await world.saver.run(world.service)
        #expect(try world.status(of: climb.id) == .deletedByUser)

        world.climb(HealthSaveWorld.session(climb.id, revision: 5, typed: 45, effort: 9))
        try await world.saver.run(world.service)
        // Also not after switching off and on.
        try await world.saver.switchOff(world.service)
        try world.switchOn()
        try await world.saver.run(world.service)
        #expect(store.own.isEmpty && store.saves.count == 1)
    }

    @Test func removeAll_removesEveryInstances_andDoesNotWriteAgain() async throws {
        _ = try await written()
        store.own.append(HealthOwnWorkout(
            id: UUID(), sync: HealthSyncID(instance: "there", activity: UUID()), version: 1,
            start: HealthTestData.ago(9_000), end: HealthTestData.ago(8_900)))

        #expect(try await world.saver.removeAll(world.service) == 2)
        try await world.saver.run(world.service)
        #expect(store.own.isEmpty && store.saves.count == 1 && store.others.count == 1)
    }

    @Test func signingOut_switchesOff_andKeepsWhatWasDeleted() throws {
        let instance = URL(string: "https://wall.example")!
        let health = HealthMemory(directory: world.memory.directory)
        let partition = HealthMemory.partition(instance: instance, account: UUID())
        let id = UUID()
        try health.saved.update(partition) {
            $0.isOn = true
            $0.records[id] = HealthSaveRecord(status: .deletedByUser, version: 1, start: HealthTestData.now)
        }

        health.forget(instance: instance)

        let state = try health.saved.read(partition)
        #expect(!state.isOn && state.records[id]?.status == .deletedByUser)
    }
}
