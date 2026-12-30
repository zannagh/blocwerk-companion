import Foundation

/// A change of some settings (proposed `PATCH /api/v1/walls/{w}/settings`); nil fields stay as they are.
struct WallSettingsChange: Codable, Hashable, Sendable {
    var name: String?
    var description: String?
    var angle: Int?
    var underMaintenance: Bool?
    var allowAnonymousKiosk: Bool?
    var allowKioskKeyboardShortcuts: Bool?
    var showScanViewOnKiosk: Bool?
    var deploymentRunnerOptOut: Bool?
}
