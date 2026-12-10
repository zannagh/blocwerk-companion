import Foundation
import Testing
@testable import Blocwerk

/// After a reinstall the memory is gone (it is not in backups): the workouts this iPhone wrote before are found again by
/// its device mark and kept in step, but only for activities the instance lists for this account.
struct HealthSaveRelinkTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    /// A week-old session written before the reinstall, and the reinstalled app switched on again today.
    private func reinstalled(effort: Int? = nil) async throws -> (HealthSaveWorld, HealthSyncActivity) {
        try world.memory.update(world.service.partition) {
            $0.isOn = true
            $0.since = HealthTestData.ago(20_000)
        }
        let climb = world.climb(HealthSaveWorld.session(from: 10_000, to: 9_940, effort: effort))
        try await world.saver.run(world.service)
        #expect(store.own.count == 1)
        let phone = HealthSaveWorld(besides: world, reinstalled: true)
        try phone.switchOn()
        return (phone, climb)
    }

    @Test func anOldWorkout_followsAChangedLength() async throws {
        let (phone, climb) = try await reinstalled()
        world.service.list = [HealthSaveWorld.session(climb.id, revision: 2, from: 10_000, to: 9_940, typed: 30)]

        try await phone.saver.run(phone.service)
        #expect(store.own.count == 1 && store.own.first?.version == 2)
        #expect(store.own.first?.end == climb.start.addingTimeInterval(30 * 60))
        #expect(try phone.status(of: climb.id) == .saved)
    }

    @Test func anOldWorkout_unchanged_isOnlyTakenIn() async throws {
        let (phone, climb) = try await reinstalled(effort: 6)

        try await phone.saver.run(phone.service)
        #expect(store.saves.count == 1 && store.efforts == [6])
        #expect(store.own.first?.effort == 6)
        #expect(try phone.status(of: climb.id) == .saved)
    }

    @Test func aLateWatchWorkout_removesTheOldOne_andItIsNotWrittenAgain() async throws {
        let (phone, climb) = try await reinstalled()
        world.watch(from: 9_990, to: 9_950)

        try await phone.saver.run(phone.service)
        #expect(store.own.isEmpty)
        #expect(try phone.status(of: climb.id) == .removed)

        store.others.removeLast()
        try await phone.saver.run(phone.service)
        #expect(store.own.isEmpty && store.saves.count == 1)
    }

    /// Deleted on the instance, or another account's: the mark has no account, so it is never asked about.
    @Test func aWorkoutOfAnActivityNotListed_isLeftAlone() async throws {
        let (phone, climb) = try await reinstalled()
        world.service.list = []

        try await phone.saver.run(phone.service)
        #expect(store.own.count == 1 && store.own.first?.sync == world.sync(climb.id))
        #expect(try phone.status(of: climb.id) == nil)
    }

    /// After the instance's address changed, its hash differs: the workouts written under the old one are not followed.
    @Test func aWorkoutMarkedForAnotherInstance_isLeftAlone() async throws {
        let (phone, climb) = try await reinstalled()
        let moved = HealthOwnWorkout(
            id: UUID(), sync: HealthSyncID(instance: "there", activity: climb.id), version: 1,
            start: climb.start, end: climb.end, device: world.device)
        store.own.append(moved)
        world.service.list = [HealthSaveWorld.session(climb.id, revision: 2, from: 10_000, to: 9_940, typed: 30)]

        try await phone.saver.run(phone.service)
        #expect(store.own.contains(moved) && store.own.count == 2)
        #expect(store.saves.map(\.sync) == [world.sync(climb.id), world.sync(climb.id)])
    }
}
