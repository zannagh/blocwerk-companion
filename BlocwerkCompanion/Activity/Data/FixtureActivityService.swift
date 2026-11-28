import Foundation

/// Sample activity for screenshots and previews (`-bwActivityFixtures YES`): nothing is saved.
struct FixtureActivityService: ActivityService {
    var hasActiveSession = false
    var now = Date.now

    var cacheIdentity: String { "fixture" }

    func progression() async throws -> Progression {
        ActivityFixtures.progression(now: now)
    }

    func activities() async throws -> [ActivitySummary] {
        ActivityFixtures.activities(now: now)
    }

    func activity(_ id: UUID) async throws -> ActivityDetail? {
        ActivityFixtures.detail(of: id, now: now)
    }

    func grid() async throws -> [DayActivity] {
        ActivityFixtures.grid(today: CalendarDay.today(now: now))
    }

    func activeSession() async throws -> ClimbingSession? {
        hasActiveSession
            ? ClimbingSession(id: ActivityFixtures.sessionId, wallId: ActivityFixtures.wallId, startedAt: now.addingTimeInterval(-2_400), endedAt: nil)
            : nil
    }

    func startSession(wallId: UUID) async throws -> ClimbingSession {
        ClimbingSession(id: ActivityFixtures.sessionId, wallId: wallId, startedAt: now, endedAt: nil)
    }

    func endSession() async throws {}

    func walls() async throws -> [MeWall] {
        [MeWall(id: ActivityFixtures.wallId, name: "Home Wall", memberCount: 4, hasPhoto: false, photoSha: nil)]
    }

    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}
