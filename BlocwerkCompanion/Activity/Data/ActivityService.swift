import Foundation

/// Where the Activity tab reads and writes: the instance's `/api/v1/me` routes (`APIActivityService`) or sample
/// data for screenshots (`FixtureActivityService`).
protocol ActivityService: GradeClimbService, PastOpenService, SessionTimeService {
    /// What a screen reloads on when it changes (the instance).
    var cacheIdentity: String { get }

    func progression() async throws -> Progression
    func activities() async throws -> [ActivitySummary]
    /// nil when the activity is not the caller's or is gone.
    func activity(_ id: UUID) async throws -> ActivityDetail?
    /// The last `ActivityPaths.gridWeeks` weeks, one cell per day, oldest first.
    func grid() async throws -> [DayActivity]
    /// The years with any activity, oldest first; nil from an instance without the route.
    func activityYears() async throws -> [Int]?
    /// One calendar year's grid, for a year older than `grid()` reaches.
    func grid(year: Int) async throws -> [DayActivity]
    /// nil when no session is open.
    func activeSession() async throws -> ClimbingSession?
    func startSession(wallId: UUID) async throws -> ClimbingSession
    /// Starts with a replay key: a retry returns the session already open and ends nothing.
    func startSession(wallId: UUID, clientRequestId: UUID) async throws -> ClimbingSession
    func endSession() async throws
    func walls() async throws -> [MeWall]
    func saveHangboard(_ request: SaveHangboardRequest) async throws
    func savePullups(_ request: SavePullupRequest) async throws
    /// Saves a session with all its sets so far and answers its id; a 404 from an instance without the route.
    func saveTraining(_ kind: TrainingKind, key: UUID, soFar request: TrainingSoFarRequest) async throws -> UUID
    /// Throws such a session away, whether any of it was saved or not.
    func throwAwayTraining(_ kind: TrainingKind, key: UUID) async throws
    func deleteHangboard(_ id: UUID) async throws
    func deletePullups(_ id: UUID) async throws
    /// Deletes one of the caller's activities; an instance without the route answers 404 or 405.
    func deleteActivity(_ id: UUID) async throws
    /// What was logged on `day`, any day; nil from an instance without the route.
    func day(_ day: CalendarDay) async throws -> DayResponse?
    /// Saves the progression window and grouping; returns the progression under them.
    func setProgression(windowDays: Int?, groupBy: String?) async throws -> Progression
    /// Sets an activity's length.
    func setDuration(_ id: UUID, minutes: Int) async throws -> ActivityDetail
    /// Sets an activity's effort rating (1 to 10); nil clears it.
    func setEffort(_ id: UUID, rating: Int?) async throws
    /// Ends this session and says which history entry it became.
    func finishSession(_ live: ClimbingSession) async throws -> SessionFinish
    /// Sets today's project of a live session; nil clears it.
    func setSessionProject(_ id: UUID, boulderId: UUID?) async throws -> ClimbingSession
    /// "Still climbing": closes later.
    func keepSession(_ live: ClimbingSession) async throws -> ClimbingSession
    /// Sets an activity's session rating (1 to 5); nil clears it.
    func setSessionRating(_ activityId: UUID, rating: Int?) async throws
    /// nil from an instance without the route.
    func effortStatistics() async throws -> EffortStatistics?
    /// Counts ratings from Apple Health in the effort statistics; only after the person said yes to that.
    func countHealthRatings() async throws
}

/// An instance or a test double without the newer routes: each says so instead of guessing.
extension ActivityService {
    func startSession(wallId: UUID, clientRequestId: UUID) async throws -> ClimbingSession {
        try await startSession(wallId: wallId)
    }

    func day(_ day: CalendarDay) async throws -> DayResponse? {
        nil
    }

    func saveTraining(_ kind: TrainingKind, key: UUID, soFar request: TrainingSoFarRequest) async throws -> UUID {
        throw APIError.status(404)
    }

    func throwAwayTraining(_ kind: TrainingKind, key: UUID) async throws {
        throw APIError.status(404)
    }

    func activityYears() async throws -> [Int]? {
        nil
    }

    func grid(year: Int) async throws -> [DayActivity] {
        throw APIError.status(404)
    }

    func setProgression(windowDays: Int?, groupBy: String?) async throws -> Progression {
        throw APIError.status(404)
    }

    func setDuration(_ id: UUID, minutes: Int) async throws -> ActivityDetail {
        throw APIError.status(404)
    }

    func setEffort(_ id: UUID, rating: Int?) async throws {
        throw APIError.status(404)
    }

    func deleteActivity(_ id: UUID) async throws {
        throw APIError.status(405)
    }

    func finishSession(_ live: ClimbingSession) async throws -> SessionFinish {
        throw APIError.status(404)
    }

    func setSessionProject(_ id: UUID, boulderId: UUID?) async throws -> ClimbingSession {
        throw APIError.status(404)
    }

    func keepSession(_ live: ClimbingSession) async throws -> ClimbingSession {
        throw APIError.status(404)
    }

    func setSessionRating(_ activityId: UUID, rating: Int?) async throws {
        throw APIError.status(404)
    }

    func effortStatistics() async throws -> EffortStatistics? {
        nil
    }

    func countHealthRatings() async throws {
        throw APIError.status(404)
    }
}
