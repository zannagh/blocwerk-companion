import Foundation

/// The web wall page's read-only cards: the leaderboard, the temperature and the look-over banner.
protocol WallCardsService: Sendable {
    func leaderboard(_ wallId: UUID) async throws -> [WallLeaderboardEntry]
    func temperature(_ wallId: UUID, range: WallTemperatureRange) async throws -> WallTemperature
    func lookOver(_ wallId: UUID) async throws -> WallLookOver
}
