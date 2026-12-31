import Foundation

/// The reader's walls of their own (`GET /api/v1/walls/allowance`): how many they have, how many their account allows
/// and their newest request for one more. Walls in a gym do not count.
struct WallAllowance: Decodable, Equatable, Sendable {
    let homeWalls: Int
    /// Nil for no limit.
    let allowed: Int?
    let mayAdd: Bool
    let request: WallMoreRequest?

    /// "You have 1 of 2 walls of your own."; nil without a limit.
    var standing: String? {
        allowed.map { "You have \(homeWalls) of \($0) walls of your own." }
    }

    /// The website's words at the limit.
    var limitWords: String {
        "You have \(homeWalls) \(homeWalls == 1 ? "wall" : "walls") of your own and your account allows "
            + "\(allowed ?? homeWalls). Walls in a gym do not count."
    }
}
