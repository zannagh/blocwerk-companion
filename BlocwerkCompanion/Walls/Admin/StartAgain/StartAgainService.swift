import Foundation

/// "Empty this wall and start again" for its admins. Never queued and never sent again by itself: it cannot be undone.
protocol StartAgainService: Sendable {
    /// Nil where it is not offered: another wall, an older server, or a reader who is no admin.
    func offer(wallId: UUID) async throws -> StartAgainOffer?
    func startAgain(wallId: UUID, scanId: UUID) async throws
}
