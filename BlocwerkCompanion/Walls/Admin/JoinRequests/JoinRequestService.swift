import Foundation

/// The requests to join a public wall, for its admins. Nothing here is queued: a decision counts once and needs the
/// instance's answer.
protocol JoinRequestService: Sendable {
    /// Who waits, oldest first; nil when the wall takes no requests or the reader may not decide them.
    func pending(wallId: UUID) async throws -> [JoinRequest]?
    func decide(wallId: UUID, requestId: UUID, _ decision: JoinRequestDecision) async throws
}
