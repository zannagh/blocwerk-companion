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

    func activeSession() async throws -> ClimbingSession? {
        try await client.getOptional(ActivityPaths.activeSession)
    }

    func startSession(wallId: UUID) async throws -> ClimbingSession {
        let data = try await client.postDocument(ActivityPaths.sessions, body: StartSessionRequest(wallId: wallId))
        return try DocumentDecoder.decode(ClimbingSession.self, from: data)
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

    func deleteHangboard(_ id: UUID) async throws {
        try await client.send(ActivityPaths.hangboard(id), method: "DELETE")
    }

    func deletePullups(_ id: UUID) async throws {
        try await client.send(ActivityPaths.pullups(id), method: "DELETE")
    }
}
