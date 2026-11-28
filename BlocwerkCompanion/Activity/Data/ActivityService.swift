import Foundation

/// Where the Activity tab reads and writes: the instance's `/api/v1/me` routes (`APIActivityService`) or sample
/// data for screenshots (`FixtureActivityService`).
protocol ActivityService: Sendable {
    /// What a screen reloads on when it changes (the instance).
    var cacheIdentity: String { get }

    func progression() async throws -> Progression
    func activities() async throws -> [ActivitySummary]
    /// nil when the activity is not the caller's or is gone.
    func activity(_ id: UUID) async throws -> ActivityDetail?
    /// The last `ActivityPaths.gridWeeks` weeks, one cell per day, oldest first.
    func grid() async throws -> [DayActivity]
    /// nil when no session is open.
    func activeSession() async throws -> ClimbingSession?
    func startSession(wallId: UUID) async throws -> ClimbingSession
    func endSession() async throws
    func walls() async throws -> [MeWall]
    func saveHangboard(_ request: SaveHangboardRequest) async throws
    func savePullups(_ request: SavePullupRequest) async throws
    func deleteHangboard(_ id: UUID) async throws
    func deletePullups(_ id: UUID) async throws
}
