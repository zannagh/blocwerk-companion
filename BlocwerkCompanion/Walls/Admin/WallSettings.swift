import Foundation

/// A wall's settings as its admin pages show them (`GET /api/v1/walls/{w}/settings`).
struct WallSettings: Codable, Hashable, Sendable {
    var name: String
    var description: String?
    /// The fallback angle, 0 (vertical) to 90.
    var angle: Int
    /// Update mode: everyone but the admin sees a "being updated" notice.
    var underMaintenance: Bool
    /// The reader's role; an admin sees the settings, a moderator the grades one.
    var myRole: WallRole
    var ownerId: UUID
    /// The single wall photo's sha; nil on a wall without one.
    var photoSha: String?
    /// Panels of a multi-panel wall (their photos are changed with a wall update).
    var panelCount: Int
    var allowAnonymousKiosk: Bool
    var allowKioskKeyboardShortcuts: Bool
    /// The wall's tablet shows the scan view; absent from an older server.
    var showScanViewOnKiosk: Bool?
    /// The reader is the admin who turned update mode on; absent from an older server.
    var underMaintenanceByMe: Bool?
    /// The server's own runner never works for this wall; absent from an older server and for a reader who is no admin.
    var deploymentRunnerOptOut: Bool?
    /// Boulders can have a grade between two neighbours ("6B+/6C"); absent from an older server.
    var inBetweenGrades: Bool?

    /// Only the owner may delete the wall; everyone else may leave it.
    func isOwned(by reader: UUID?) -> Bool {
        reader == ownerId
    }

    /// The largest photo the instance takes.
    static let photoLimit = 20 * 1024 * 1024

    /// The app may set a photo only on a wall with none and no panels; any other wall changes its photos with a
    /// wall update.
    var canAddPhoto: Bool {
        photoSha == nil && panelCount == 0
    }
}
