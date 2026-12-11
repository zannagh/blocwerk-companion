import Foundation
import Testing
@testable import Blocwerk

/// Without reading workouts allowed, nothing at all is written to Health: no new workout, no new version, no rating.
struct HealthSaveNoReadTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func outcome(_ id: UUID) -> HealthSaveOutcome? {
        world.saver.outcome(of: id, world.service)
    }

    /// Written while reading worked; then reading is refused.
    private func writtenThenRefused(effort: Int? = nil) async throws -> HealthSyncActivity {
        try world.switchOn()
        let climb = world.climb(HealthSaveWorld.session(effort: effort))
        try await world.saver.run(world.service)
        #expect(store.saves.count == 1)
        store.readingRefused = true
        return climb
    }

    /// An earlier build let the climber say they record no other workouts; that answer no longer lets anything through.
    @Test func theOldNoOtherWorkoutsAnswer_addsNothing() async throws {
        try world.switchOn()
        let climb = world.climb()
        store.readingRefused = true
        let file = world.memory.directory.appending(path: "\(world.service.partition).json")
        var json = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
        json["hasNoOtherWorkouts"] = true
        try JSONSerialization.data(withJSONObject: json).write(to: file)

        try await world.saver.run(world.service)

        #expect(store.saves.isEmpty)
        #expect(outcome(climb.id) == .notSaved(.cantSeeOthers))
        #expect(try await world.saver.status(world.service) == .seesNoOthers)
    }

    @Test func aChangedLength_isNotWrittenAgain() async throws {
        let climb = try await writtenThenRefused()
        world.climb(HealthSaveWorld.session(climb.id, revision: 2, typed: 30))

        try await world.saver.run(world.service)

        #expect(store.saves.count == 1)
        #expect(store.own.first?.end == climb.end)
        #expect(outcome(climb.id) == .keptNotUpdated)
        #expect(outcome(climb.id)?.isProblem == false)
    }

    @Test func aChangedRating_isNotWritten() async throws {
        let climb = try await writtenThenRefused(effort: 4)
        let efforts = store.efforts
        world.climb(HealthSaveWorld.session(climb.id, revision: 2, effort: 8))

        try await world.saver.run(world.service)

        #expect(store.saves.count == 1)
        #expect(store.efforts == efforts)
    }
}
