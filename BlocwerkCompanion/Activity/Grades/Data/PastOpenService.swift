import Foundation

/// A past session that stays open for logging. An instance older than these routes answers 404: the caller then
/// falls back to `addPastSession`, which takes its boulders in the same request.
protocol PastOpenService: Sendable {
    /// Opens a past session in a gym or on a home wall; a refusal is `APIError.rejected` with the instance's sentence.
    func openPastSession(_ request: PastOpenRequest) async throws -> ClimbingSession
    /// The session that is open for logging; nil when none is, or from an older instance.
    func loggingSession() async throws -> ClimbingSession?
    /// Closes it for logging; safe to repeat.
    func finishLogging(_ id: UUID) async throws -> ClimbingSession
}

extension PastOpenService {
    func openPastSession(_ request: PastOpenRequest) async throws -> ClimbingSession {
        throw APIError.status(404)
    }

    func loggingSession() async throws -> ClimbingSession? {
        nil
    }

    func finishLogging(_ id: UUID) async throws -> ClimbingSession {
        throw APIError.status(404)
    }
}
