import Foundation

extension APIClient {
    /// The caller's live session wherever it is, nil when none is open. A 404 may also mean an instance without that
    /// route, so the wall sessions' own route is asked before it counts as none.
    func liveSession() async throws -> ClimbingSession? {
        if let session: ClimbingSession = try await getOptional(ActivityPaths.anyActiveSession) {
            return session
        }
        return try await getOptional(ActivityPaths.activeSession)
    }
}
