import Foundation

/// The wall page's lines about the first photo and the 3D scan, for the wall's members.
protocol WallStandingService: Sendable {
    /// Nil on an older server, or for a reader who is no member.
    func standing(wallId: UUID) async throws -> WallPageStanding?
    func retryPhoto(wallId: UUID) async throws
}
