import Foundation
import Testing
@testable import Blocwerk

/// HealthKit keeps a rating when the workout version it belongs to is deleted: it goes with that version, unless it
/// belongs to the version that is kept.
struct HealthSaveStrayRatingTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func written(effort: Int?) async throws -> HealthSyncActivity {
        try world.switchOn()
        let climb = world.climb(HealthSaveWorld.session(effort: effort))
        try await world.saver.run(world.service)
        #expect(store.own.count == 1)
        return climb
    }

    @Test(arguments: [true, false])
    func aNewLength_withTheRatingCleared_leavesNoRating(healthReplaces: Bool) async throws {
        store.replacesOlder = healthReplaces
        let climb = try await written(effort: 6)
        world.climb(HealthSaveWorld.session(climb.id, revision: 2, typed: 30))

        try await world.saver.run(world.service)
        #expect(store.own.count == 1 && store.own.first?.version == 2)
        #expect(store.ratings.isEmpty)
    }

    @Test func aNewLength_withTheSameRating_keepsOnlyTheNewVersionsRating() async throws {
        let climb = try await written(effort: 6)
        world.climb(HealthSaveWorld.session(climb.id, revision: 2, typed: 30, effort: 6))

        try await world.saver.run(world.service)
        let kept = try #require(store.own.first)
        #expect(store.ratings == [FakeHealthRating(sync: kept.sync, workout: kept.id, effort: 6)])
    }

    @Test func ratingsNotAllowed_leaveTheOldRating_untilAllowedAgain() async throws {
        let climb = try await written(effort: 6)
        store.maySaveEffort = false
        world.climb(HealthSaveWorld.session(climb.id, revision: 2, typed: 30, effort: 6))

        try await world.saver.run(world.service)
        #expect(store.own.count == 1 && store.ratings.count == 1)
        #expect(store.ratings.first?.workout != store.own.first?.id)

        store.maySaveEffort = true
        try await world.saver.run(world.service)
        let kept = try #require(store.own.first)
        #expect(store.ratings == [FakeHealthRating(sync: kept.sync, workout: kept.id, effort: 6)])
    }

    @Test func aLeftOverVersion_goesWithItsRating() async throws {
        let climb = try await written(effort: 6)
        let sync = world.sync(climb.id)
        let older = HealthOwnWorkout(id: UUID(), sync: sync, version: 0, start: climb.start, end: climb.end, effort: 3)
        store.own.append(older)
        store.ratings.append(FakeHealthRating(sync: sync, workout: older.id, effort: 3))

        try await world.saver.run(world.service)
        let kept = try #require(store.own.first)
        #expect(store.own.count == 1 && kept.version == 1)
        #expect(store.ratings == [FakeHealthRating(sync: sync, workout: kept.id, effort: 6)])
    }

    @Test func anotherActivitysRating_isLeftAlone() async throws {
        _ = try await written(effort: 6)
        let other = FakeHealthRating(sync: world.sync(UUID()), workout: UUID(), effort: 2)
        store.ratings.append(other)

        try await world.saver.run(world.service)
        #expect(store.ratings.contains(other) && store.ratings.count == 2)
    }
}
