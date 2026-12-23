import Foundation

/// The web wall page's read-only cards: the leaderboard, the temperature and the look-over banner (with its "All checked").
protocol WallCardsService: Sendable {
    func leaderboard(_ wallId: UUID) async throws -> [WallLeaderboardEntry]
    func temperature(_ wallId: UUID, range: WallTemperatureRange) async throws -> WallTemperature
    func lookOver(_ wallId: UUID) async throws -> WallLookOver
    /// Finishes a look-over with nothing open; refused while a finding is. The state after it, when the instance says it.
    func finishLookOver(_ wallId: UUID) async throws -> WallLookOver?
}
