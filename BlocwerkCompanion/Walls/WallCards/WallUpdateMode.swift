import Foundation

/// Whether update mode hides a wall from the reader, as on the web: everyone but the admin who turned it on sees
/// "This wall is currently being updated". The wall document says it (and so works offline); the settings answer for
/// an older server whose document does not.
enum WallUpdateMode {
    static func hides(_ wall: WallDocument, readerId: UUID?, settings: WallSettings? = nil) -> Bool {
        if let isOn = wall.underMaintenance {
            // A reader of no known id counts as "not the admin", as a share link does on the web.
            return isOn && (readerId == nil || wall.maintenanceByUserId != readerId)
        }
        guard let settings, settings.underMaintenance else {
            return false
        }
        return !(settings.underMaintenanceByMe ?? (settings.myRole == .admin))
    }
}
