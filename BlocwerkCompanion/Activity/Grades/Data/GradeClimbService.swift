import Foundation

/// Sessions and climbs by grade. An instance older than these routes answers 404; nothing is then tried on another route,
/// which could start a session on a wall or lose the gym.
protocol GradeClimbService: Sendable {
    /// Whether the instance has these routes.
    func takesGradeClimbs() async throws -> Bool
    /// Starts a session in no place; the instance ends one that is still open.
    func startGradeSession(clientRequestId: UUID) async throws -> ClimbingSession
    /// Starts a session in the gym; the instance ends one that is still open. The same key again answers the session it started.
    func startGymSession(gymId: UUID, clientRequestId: UUID) async throws -> ClimbingSession
    /// Adds a session that is over, in a gym or in no place; one that is live stays open.
    func addPastSession(_ session: PastSessionRequest) async throws -> SessionFinish
    /// Logs a climb in the gym, or in none.
    func logClimb(_ climb: GradeClimbRequest, gymId: UUID?) async throws -> GradeClimb
    func deleteClimb(_ id: UUID, gymId: UUID?) async throws
    /// Moves one of the reader's own climbs to another time. A bare 404 or 405 is an instance without the routes; a
    /// refusal comes as `APIError.rejected` with the instance's sentence.
    func moveClimb(_ kind: ClimbKind, id: UUID, to request: ClimbMoveRequest) async throws -> ClimbMove
    /// Saves the account's preferred grading system.
    func saveGradeScale(usesFont: Bool) async throws
}

extension GradeClimbService {
    func takesGradeClimbs() async throws -> Bool {
        false
    }

    func startGradeSession(clientRequestId: UUID) async throws -> ClimbingSession {
        throw APIError.status(404)
    }

    func startGymSession(gymId: UUID, clientRequestId: UUID) async throws -> ClimbingSession {
        throw APIError.status(404)
    }

    func addPastSession(_ session: PastSessionRequest) async throws -> SessionFinish {
        throw APIError.status(404)
    }

    func logClimb(_ climb: GradeClimbRequest, gymId: UUID?) async throws -> GradeClimb {
        throw APIError.status(404)
    }

    func deleteClimb(_ id: UUID, gymId: UUID?) async throws {
        throw APIError.status(404)
    }

    func moveClimb(_ kind: ClimbKind, id: UUID, to request: ClimbMoveRequest) async throws -> ClimbMove {
        throw APIError.status(404)
    }

    func saveGradeScale(usesFont: Bool) async throws {
        throw APIError.status(404)
    }
}
