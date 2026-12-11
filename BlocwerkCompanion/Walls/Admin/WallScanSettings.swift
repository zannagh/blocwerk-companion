import Foundation

/// The scans the wall received (`GET /api/v1/walls/{w}/scan-mode`). The route's `mode` is no longer read: every wall takes
/// scans, and the server ignores the former switch.
struct WallScanSettings: Codable, Hashable, Sendable {
    var scans: [WallScanSummary]
    /// The reader may remove received scans (a site admin).
    var mayDeleteScans: Bool
}
