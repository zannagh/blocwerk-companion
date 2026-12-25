import Foundation

/// The wall's current panel update, as the review and Apply follow it.
extension APIClient {
    /// The open run, or one finished within the last day; nil when there is none (404).
    func currentUpdateRun(_ wallId: UUID) async throws -> UpdateRunState? {
        try await getOptional("/api/walls/\(WallPaths.id(wallId))/refresh")
    }

    /// Throws away this failed run and nothing else: not a newer update, which another admin may have begun meanwhile, and
    /// not this one once it is no longer failed.
    func putAwayFailedUpdate(_ wallId: UUID, runId: UUID) async throws {
        guard let current = try await currentUpdateRun(wallId), current.id == runId, current.hasFailed else {
            return
        }
        do {
            // By its id: the instance refuses it (404) once another run is the wall's current one.
            try await discardUpdate(wallId, runId: runId)
        } catch APIError.status(404) {
            return
        }
    }

    func updateRun(_ wallId: UUID, runId: UUID) async throws -> UpdateRunState {
        try await getDocument(Self.refreshPath(wallId, runId))
    }
}
