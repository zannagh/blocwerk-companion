import Foundation
import Testing
@testable import Blocwerk

/// The review's attacks on deleting, second phones, ratings and the settings.
struct HealthSaveAttackTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func written(effort: Int? = nil) async throws -> HealthSyncActivity {
        try world.switchOn()
        let climb = world.climb(HealthSaveWorld.session(effort: effort))
        try await world.saver.run(world.service)
        #expect(store.own.count == 1)
        return climb
    }

    @Test func twoDeletedByUser_oneCleanupFails() async throws {
        try world.switchOn()
        let first = HealthSaveWorld.session(from: 300, to: 240)
        let second = HealthSaveWorld.session(from: 200, to: 140)
        world.climbs([first, second])
        try await world.saver.run(world.service)
        #expect(store.saves.count == 2)

        store.climberDeletes(world.sync(first.id))
        store.climberDeletes(world.sync(second.id))
        store.failsDeletingSync = world.sync(first.id)
        await #expect(throws: (any Error).self) { try await world.saver.run(world.service) }
        store.failsDeletingSync = nil
        try await world.saver.run(world.service)

        #expect(store.saves.count == 2 && store.own.isEmpty)
        #expect(try world.status(of: first.id) == .deletedByUser && world.status(of: second.id) == .deletedByUser)
    }

    @Test func deletedByUserRecord_staysWhenAnotherCopyShowsUp() async throws {
        let climb = try await written()
        let copy = try #require(store.own.first)
        store.own = []
        try await world.saver.run(world.service)

        store.own = [copy]
        try await world.saver.run(world.service)

        #expect(try world.status(of: climb.id) == .deletedByUser)
        #expect(store.own.isEmpty && store.saves.count == 1)
    }

    @Test func deletedOnOtherPhone_notRewrittenHere() async throws {
        let climb = try await written()
        let other = HealthSaveWorld(besides: world)
        try other.switchOn()
        try await other.saver.run(other.service)
        #expect(store.saves.count == 1 && store.own.count == 1)

        store.climberDeletes(world.sync(climb.id))
        try await other.saver.run(other.service)
        try await world.saver.run(world.service)

        #expect(store.saves.count == 1 && store.own.isEmpty)
        #expect(try world.status(of: climb.id) == .deletedByUser)
    }

    @Test func removeAllCutOff_staysRemovedByUser() async throws {
        let climb = try await written()
        store.failsDeleting = true
        await #expect(throws: (any Error).self) { try await world.saver.removeAll(world.service) }
        store.failsDeleting = false

        try await world.saver.run(world.service)

        #expect(try world.status(of: climb.id) == .deletedByUser)
        #expect(store.own.isEmpty && store.saves.count == 1)
    }

    @Test func ratingDeletedInHealth_notPutBack() async throws {
        let climb = try await written(effort: 6)
        store.own[0].effort = nil

        try await world.saver.run(world.service)
        #expect(store.efforts == [6] && store.own.first?.effort == nil)

        // Another rating in Blocwerk is set again.
        world.climb(HealthSaveWorld.session(climb.id, effort: 8))
        try await world.saver.run(world.service)
        #expect(store.efforts == [6, 8] && store.own.first?.effort == 8)
    }

    @Test func switchOnAgainWhileOn_keepsSince() async throws {
        try world.switchOn()
        try await world.saver.switchOn(world.service)
        #expect(try world.memory.read(world.service.partition).since == HealthTestData.ago(1_440))
    }

    @Test func removeAll_notAllowed_doesNotReportSuccess() async throws {
        _ = try await written()
        store.maySave = false
        await #expect(throws: (any Error).self) { try await world.saver.removeAll(world.service) }
        #expect(store.own.count == 1)
    }

    @Test func oneOtherActivityFails_doesNotStopLook() async throws {
        try world.switchOn()
        world.climbs([HealthSaveWorld.session(from: 200, to: 140), HealthSaveWorld.session(from: 60, to: 5)])
        store.failsSaving = true

        let failure = await #expect(throws: HealthSaveFailure.self) { try await world.saver.run(world.service) }
        #expect(failure?.next == HealthTestData.ago(-10))
    }
}
