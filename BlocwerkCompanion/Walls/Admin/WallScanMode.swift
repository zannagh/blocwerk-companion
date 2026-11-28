import Foundation

/// How the wall is updated: panel photos, or scans from the iPhone app.
enum WallScanMode: String, Codable, Sendable {
    case panels = "Panels"
    case scan = "Scan"
}
