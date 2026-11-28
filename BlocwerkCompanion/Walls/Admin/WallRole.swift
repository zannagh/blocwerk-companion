import Foundation

/// A member's role on a wall, as the server names it.
enum WallRole: String, Codable, CaseIterable, Sendable, Identifiable {
    case member = "Member"
    case moderator = "Moderator"
    case admin = "Admin"

    var id: Self { self }
}
