import Foundation

/// The wall's current panel update, as the review and Apply follow it.
extension APIClient {
    /// The open run, or one finished within the last day; nil when there is none (404).
    func currentUpdateRun(_ wallId: UUID) async throws -> UpdateRunState? {
        try await getOptional("/api/walls/\(WallPaths.id(wallId))/refresh")
    }

    func updateRun(_ wallId: UUID, runId: UUID) async throws -> UpdateRunState {
        try await getDocument(Self.refreshPath(wallId, runId))
    }
}
