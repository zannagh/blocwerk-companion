import Foundation

/// One scan of the wall, as the settings list it (the server's `WallScanSummary`). The processing and retention fields are
/// optional, so an older server's list still reads.
struct WallScanSummary: Codable, Hashable, Sendable, Identifiable {
    let scanId: UUID
    let createdAt: Date
    /// Nil while it is still uploading.
    let receivedAt: Date?
    let stage: String?
    let deviceModel: String?
    let totalBytes: Int
    let synthetic: Bool
    var status: ScanState?
    /// When retention deletes something of it; nil when nothing is scheduled.
    var deletesAt: Date?
    /// True when the whole scan goes then, false when only its raw files.
    var deletesScan: Bool?
    var rawRemovedAt: Date?
    var rawRemoving: Bool?
    /// How its last result was placed (grade, warnings, tips); nil before one, or from an older server.
    var placement: ScanPlacementReport?

    var id: UUID { scanId }

    /// "Scan of 28 Nov 2026, 07:00 · iPhone 17 Pro · 812 MB: Received".
    var line: String {
        let when = createdAt.formatted(.dateTime.day().month(.abbreviated).year().hour().minute()
            .locale(Locale(identifier: "en_GB")))
        let state = stage ?? status?.label ?? "Uploading"
        return "Scan of \(when) · \(deviceModel ?? "device") · \(totalBytes / (1024 * 1024)) MB: \(state)"
    }
}
