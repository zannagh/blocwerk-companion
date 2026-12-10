import Foundation
import Testing
@testable import Blocwerk

/// Which workouts of other sources make this app's workout a duplicate: climbing ones that share any time with it.
struct HealthSaveDuplicateTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func written() async throws -> HealthSyncActivity {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        #expect(store.own.count == 1)
        return climb
    }

    @Test func onlyClimbingWorkoutsCount() {
        let start = HealthTestData.ago(100)
        let end = HealthTestData.ago(40)
        let others = [
            HealthOtherWorkout(start: start, end: end, isClimbing: false),
            HealthOtherWorkout(start: start, end: end, isClimbing: true),
        ]
        #expect(HealthSaveRun.duplicates(others) == [DateInterval(start: start, end: end)])
    }

    @Test func aWorkoutOfAnotherKind_doesNotStopTheWrite() async throws {
        try world.switchOn()
        world.climb()
        world.watch(from: 130, to: 20, climbing: false)

        try await world.saver.run(world.service)
        #expect(store.saves.count == 1)
    }

    @Test func aLateWorkoutOfAnotherKind_leavesOursAlone() async throws {
        let climb = try await written()
        world.watch(from: 70, to: 50, climbing: false)

        try await world.saver.run(world.service)
        #expect(store.own.count == 1)
        #expect(try world.status(of: climb.id) == .saved)
    }

    @Test func aLateClimbingWorkout_removesOnlyOurs() async throws {
        let climb = try await written()
        let theirs = HealthOwnWorkout(
            id: UUID(), sync: HealthSyncID(instance: "there", activity: UUID()), version: 1,
            start: HealthTestData.ago(9_000), end: HealthTestData.ago(8_900))
        store.own.append(theirs)
        world.watch(from: 45, to: 30)
        let watchWorkouts = store.others

        try await world.saver.run(world.service)
        #expect(store.own == [theirs])
        #expect(store.others == watchWorkouts)
        #expect(try world.status(of: climb.id) == .removed)
    }

    @Test func aLongerLengthThatOnlyReachesAnotherKind_isStillReplaced() async throws {
        let climb = try await written()
        world.watch(from: 30, to: 10, climbing: false)

        world.climb(HealthSaveWorld.session(climb.id, revision: 2, typed: 80))
        try await world.saver.run(world.service)
        #expect(store.own.count == 1 && store.own.first?.version == 2)
        #expect(store.saves.map(\.end) == [climb.end, climb.start.addingTimeInterval(80 * 60)])
    }

    @Test func ourOwnWorkoutForAnotherAccount_stillStopsASecondOne() async throws {
        try world.switchOn()
        store.own = [HealthOwnWorkout(
            id: UUID(), sync: HealthSyncID(instance: "there", activity: UUID()), version: 1,
            start: HealthTestData.ago(90), end: HealthTestData.ago(60))]
        world.climb()

        try await world.saver.run(world.service)
        #expect(store.saves.isEmpty && store.own.count == 1)
    }
}
