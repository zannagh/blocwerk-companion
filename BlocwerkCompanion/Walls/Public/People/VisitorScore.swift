import Foundation

/// A row of the leaderboard a wall shows its visitors.
struct VisitorScore: Decodable, Equatable, Sendable {
    let name: String
    let madeUp: Bool
    let hardestSend: String?
    let score: Int
}
