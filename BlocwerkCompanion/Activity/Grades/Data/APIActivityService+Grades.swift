import Foundation

extension APIActivityService {
    /// The list answers 200 also when it is empty, so a 404 is an instance without the routes.
    func takesGradeClimbs() async throws -> Bool {
        do {
            try await client.send(ActivityPaths.climbs(gymId: nil) + "?limit=1", method: "GET")
            return true
        } catch APIError.status(404) {
            return false
        }
    }

    func startGradeSession(clientRequestId: UUID) async throws -> ClimbingSession {
        let body = StartGradeSessionRequest(clientRequestId: clientRequestId)
        return try DocumentDecoder.decode(ClimbingSession.self, from: try await client.postDocument(ActivityPaths.gradeSessions, body: body))
    }

    func startGymSession(gymId: UUID, clientRequestId: UUID) async throws -> ClimbingSession {
        let body = StartGradeSessionRequest(clientRequestId: clientRequestId)
        return try DocumentDecoder.decode(ClimbingSession.self, from: try await client.postDocument(ActivityPaths.gymSessions(gymId), body: body))
    }

    func addPastSession(_ session: PastSessionRequest) async throws -> SessionFinish {
        try DocumentDecoder.decode(SessionFinish.self, from: try await client.postDocument(ActivityPaths.pastSessions, body: session))
    }

    func logClimb(_ climb: GradeClimbRequest, gymId: UUID?) async throws -> GradeClimb {
        try DocumentDecoder.decode(GradeClimb.self, from: try await client.postDocument(ActivityPaths.climbs(gymId: gymId), body: climb))
    }

    func deleteClimb(_ id: UUID, gymId: UUID?) async throws {
        try await client.send(ActivityPaths.climb(id, gymId: gymId), method: "DELETE")
    }

    func moveClimb(_ kind: ClimbKind, id: UUID, to request: ClimbMoveRequest) async throws -> ClimbMove {
        try await client.worded("PUT", kind.path(of: id), body: request)
    }

    func saveGradeScale(usesFont: Bool) async throws {
        _ = try await APIProfileService(client: client).update(ProfilePatch(gradeScale: GradeScalePreference.name(usesFont: usesFont)))
    }
}
