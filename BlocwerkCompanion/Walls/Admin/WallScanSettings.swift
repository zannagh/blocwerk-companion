import Foundation

/// The "iPhone scan" setting and the scans the wall received (proposed `GET /api/v1/walls/{w}/scan-mode`).
struct WallScanSettings: Codable, Hashable, Sendable {
    var mode: WallScanMode
    /// False once a scan has been applied: the wall cannot go back to panel photos from here.
    var canSwitchToPanels: Bool
    var scans: [WallScanSummary]
    /// The reader may remove received scans (a site admin).
    var mayDeleteScans: Bool

    /// The setting can be turned on, or off while no scan was applied.
    var canToggle: Bool {
        mode == .panels || canSwitchToPanels
    }

    static let lockedMessage =
        "This wall has been moved onto an iPhone scan. To go back to panel photos, start a panel update instead."
}
