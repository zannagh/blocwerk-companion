import Foundation

/// A wall's settings as its admin pages show them (proposed `GET /api/v1/walls/{w}/settings`).
struct WallSettings: Codable, Hashable, Sendable {
    var name: String
    var description: String?
    /// The fallback angle, 0 (vertical) to 90.
    var angle: Int
    /// Update mode: everyone but the admin sees a "being updated" notice.
    var underMaintenance: Bool
    /// The reader's role; only an admin sees the settings.
    var myRole: WallRole
    var ownerId: UUID
    /// The single wall photo's sha; nil on a wall without one.
    var photoSha: String?
    /// Panels of a multi-panel wall (their photos are changed with a wall update).
    var panelCount: Int
    var allowAnonymousKiosk: Bool
    var allowKioskKeyboardShortcuts: Bool
}
