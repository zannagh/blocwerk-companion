import Foundation
import Testing
@testable import Blocwerk

/// A session across 00:00 UTC (01:00 or 02:00 in Berlin). The instance keeps such a session in one piece while it
/// is climbed; the logged items, though, are grouped into activities by UTC day.
struct HealthSaveMidnightTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }
    /// Minutes since the last 00:00 UTC before the tests' "now".
    private let midnight = HealthTestData.now.timeIntervalSince1970.truncatingRemainder(dividingBy: 86_400) / 60

    @Test func oneActivityAcrossMidnight_isWrittenWholeAndOnce() async throws {
        try world.switchOn()
        let climb = world.climb(HealthSaveWorld.session(from: midnight + 30, to: midnight - 45))

        try await world.saver.run(world.service)
        try await world.saver.run(world.service)

        #expect(store.saves.map(\.start) == [climb.start])
        #expect(store.saves.map(\.end) == [climb.end])
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        #expect(!utc.isDate(climb.start, inSameDayAs: climb.end))
    }

    /// Climbs logged on both days make two activities; the instance then gives neither the session's times, so
    /// nothing is written (never two half workouts).
    @Test func climbsOnBothDays_writeNothing() async throws {
        try world.switchOn()
        let before = HealthSaveWorld.session(from: midnight + 60, to: midnight + 5, source: "Events")
        let after = HealthSaveWorld.session(from: midnight - 5, to: midnight - 60, source: "Events")
        world.service.list = [before, after]
        // The instance links the ended session to the later activity.
        let session = HealthEndedSession(start: before.start, end: after.end, activity: after.id)
        try world.saver.noteEnded(session, world.service)

        try await world.saver.run(world.service)

        #expect(store.saves.isEmpty)
    }
}
