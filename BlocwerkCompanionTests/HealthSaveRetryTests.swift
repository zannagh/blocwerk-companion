import Foundation
import Testing
@testable import Blocwerk

/// Whatever fails is tried again on the next run, without doubling anything.
struct HealthSaveRetryTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func failingRun() async {
        await #expect(throws: (any Error).self) { try await world.saver.run(world.service) }
    }

    @Test func aLockedPhone_changesNothing_andTheNextRunWrites() async throws {
        try world.switchOn()
        let climb = world.climb()
        store.isLocked = true
        await failingRun()
        #expect(try world.status(of: climb.id) == nil)

        store.isLocked = false
        try await world.saver.run(world.service)
        store.isLocked = true
        await failingRun()
        #expect(try world.status(of: climb.id) == .saved)
        #expect(store.own.count == 1)
    }

    @Test func lockedRightAfterSaving_isTakenInLater_notWrittenAgain() async throws {
        try world.switchOn()
        let climb = world.climb(HealthSaveWorld.session(effort: 2))
        store.locksAfterSaving = true
        await failingRun()
        #expect(try world.status(of: climb.id) == nil)

        store.isLocked = false
        try await world.saver.run(world.service)
        #expect(store.saves.count == 1 && store.own.map(\.effort) == [2])
        #expect(try world.status(of: climb.id) == .saved)
    }

    @Test func failedSavesAndRatings_areTriedAgain() async throws {
        try world.switchOn()
        world.climb(HealthSaveWorld.session(effort: 3))
        store.failsSaving = true
        await failingRun()
        store.failsSaving = false
        store.failsEffort = true
        await failingRun()
        store.failsEffort = false
        try await world.saver.run(world.service)

        #expect(store.saves.count == 1 && store.own.map(\.effort) == [3])
    }

    @Test func aFailedRemoval_isTriedAgain_andIsNotTakenForTheClimbersDeletion() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        world.watch(from: 110, to: 30)
        store.failsDeleting = true
        await failingRun()
        // The write after the failed removal must not count it as saved again.
        #expect(try world.status(of: climb.id) == .removed)
        store.failsDeleting = false
        try await world.saver.run(world.service)

        #expect(store.own.isEmpty)
        #expect(try world.status(of: climb.id) == .removed)
    }

    @Test func aLeftOverOlderVersion_isCleanedUp_andAnUnnotedWorkoutTakenIn() async throws {
        try world.switchOn()
        let climb = world.climb()
        let sync = HealthSyncID(instance: "here", activity: climb.id)
        store.own = [1, 2].map {
            HealthOwnWorkout(id: UUID(), sync: sync, version: $0, start: climb.start, end: climb.end)
        }
        try await world.saver.run(world.service)

        #expect(store.own.map(\.version) == [2] && store.saves.isEmpty)
        #expect(try world.status(of: climb.id) == .saved)
    }

    @Test func anUnreachableInstance_removesNothing() async throws {
        try world.switchOn()
        world.climb()
        try await world.saver.run(world.service)
        world.service.fails = true
        await failingRun()
        #expect(store.own.count == 1)
    }
}
