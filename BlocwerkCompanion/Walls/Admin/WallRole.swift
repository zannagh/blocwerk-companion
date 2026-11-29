import Foundation

/// A member's role on a wall, as the server names it.
enum WallRole: String, Codable, CaseIterable, Sendable, Identifiable {
    case member = "Member"
    case moderator = "Moderator"
    case admin = "Admin"
    /// Read-only: sees the wall, and the instance refuses every change from them, their own ticks included.
    case guest = "Guest"

    var id: Self { self }

    /// What the role picker says.
    var label: String {
        self == .guest ? "Guest (read-only)" : rawValue
    }
}
