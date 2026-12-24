import Foundation

/// The Activity tab's data from one instance, signed with the device key (`APIClient` signs out on a 401).
struct APIActivityService: ActivityService {
    let client: APIClient

    var cacheIdentity: String {
        WallCaches.partition(for: client.baseURL)
    }

    func progression() async throws -> Progression {
        try await client.getDocument(ActivityPaths.progression)
    }

    func activities() async throws -> [ActivitySummary] {
        try await client.getDocument(ActivityPaths.activities)
    }

    func activity(_ id: UUID) async throws -> ActivityDetail? {
        try await client.getOptional(ActivityPaths.activity(id))
    }

    func grid() async throws -> [DayActivity] {
        try await client.getDocument(ActivityPaths.grid(weeks: ActivityPaths.gridWeeks))
    }

    func activityYears() async throws -> [Int]? {
        try await client.getOptional(ActivityPaths.activityYears)
    }

    func grid(year: Int) async throws -> [DayActivity] {
        try await client.getDocument(ActivityPaths.grid(year: year))
    }

    func activeSession() async throws -> ClimbingSession? {
        try await client.liveSession()
    }

    func startSession(wallId: UUID) async throws -> ClimbingSession {
        let data = try await client.postDocument(ActivityPaths.sessions, body: StartSessionRequest(wallId: wallId))
        return try DocumentDecoder.decode(ClimbingSession.self, from: data)
    }

    func startSession(wallId: UUID, clientRequestId: UUID) async throws -> ClimbingSession {
        let body = StartSessionRequest(wallId: wallId, clientRequestId: clientRequestId)
        let data = try await client.postDocument(ActivityPaths.sessions, body: body)
        return try DocumentDecoder.decode(ClimbingSession.self, from: data)
    }

    func day(_ day: CalendarDay) async throws -> DayResponse? {
        try await client.getOptional(ActivityPaths.day(day))
    }

    func setProgression(windowDays: Int?, groupBy: String?) async throws -> Progression {
        let body = try JSONEncoder().encode(ProgressionSettingsRequest(windowDays: windowDays, groupBy: groupBy))
        return try DocumentDecoder.decode(Progression.self, from: try await client.send(ActivityPaths.progression, method: "PATCH", body: body))
    }

    func setDuration(_ id: UUID, minutes: Int) async throws -> ActivityDetail {
        let body = try JSONEncoder().encode(ActivityDurationRequest(durationMinutes: minutes))
        return try DocumentDecoder.decode(ActivityDetail.self, from: try await client.send(ActivityPaths.activity(id), method: "PATCH", body: body))
    }

    func setEffort(_ id: UUID, rating: Int?) async throws {
        let body = try JSONEncoder().encode(ActivityEffortRequest(effort: rating))
        try await client.send(ActivityPaths.effort(id), method: "PUT", body: body)
    }

    func effortStatistics() async throws -> EffortStatistics? {
        try await client.getOptional(ActivityPaths.effortStatistics)
    }

    func countHealthRatings() async throws {
        let body = try JSONEncoder().encode(HealthOptInRequest(enabled: true))
        try await client.send(ActivityPaths.ratingsCount, method: "PUT", body: body)
    }

    func endSession() async throws {
        try await client.send(ActivityPaths.endSession, method: "POST")
    }

    func walls() async throws -> [MeWall] {
        try await client.getDocument(WallPaths.meWalls)
    }

    func saveHangboard(_ request: SaveHangboardRequest) async throws {
        try await client.postDocument(ActivityPaths.hangboard, body: request)
    }

    func savePullups(_ request: SavePullupRequest) async throws {
        try await client.postDocument(ActivityPaths.pullups, body: request)
    }

    func saveTraining(_ kind: TrainingKind, key: UUID, soFar request: TrainingSoFarRequest) async throws -> UUID {
        let body = try JSONEncoder().encode(request)
        let data = try await client.send(ActivityPaths.training(kind, key: key), method: "PUT", body: body)
        return try JSONDecoder().decode(SavedTraining.self, from: data).id
    }

    func throwAwayTraining(_ kind: TrainingKind, key: UUID) async throws {
        try await client.send(ActivityPaths.training(kind, key: key), method: "DELETE")
    }

    func deleteHangboard(_ id: UUID) async throws {
        try await client.send(ActivityPaths.hangboard(id), method: "DELETE")
    }

    func deletePullups(_ id: UUID) async throws {
        try await client.send(ActivityPaths.pullups(id), method: "DELETE")
    }

    func deleteActivity(_ id: UUID) async throws {
        try await client.send(ActivityPaths.activity(id), method: "DELETE")
    }
}
