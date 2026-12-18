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

    /// The settings to judge update mode by after a read of the wall. They are read only for an older server, whose
    /// wall document does not say update mode. A read that fails keeps the last known settings: forgetting them
    /// would show a wall that update mode hides.
    static func settings(
        for wall: WallDocument?, keeping last: WallSettings?, read: @Sendable () async throws -> WallSettings?
    ) async -> WallSettings? {
        guard let wall, wall.underMaintenance == nil else {
            return last
        }
        return (try? await read()) ?? last
    }
}
