import Foundation

/// One scan of the wall, as the settings list it (the server's `WallScanSummary`).
struct WallScanSummary: Codable, Hashable, Sendable, Identifiable {
    let scanId: UUID
    let createdAt: Date
    /// Nil while it is still uploading.
    let receivedAt: Date?
    let stage: String?
    let deviceModel: String?
    let totalBytes: Int
    let synthetic: Bool

    var id: UUID { scanId }

    /// "Scan of 28 Nov 2026, 07:00 · iPhone 17 Pro · 812 MB: Received".
    var line: String {
        let when = createdAt.formatted(.dateTime.day().month(.abbreviated).year().hour().minute()
            .locale(Locale(identifier: "en_GB")))
        return "Scan of \(when) · \(deviceModel ?? "device") · \(totalBytes / (1024 * 1024)) MB: \(stage ?? "Uploading")"
    }
}
