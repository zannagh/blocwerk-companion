import Foundation

/// What a scan upload reports to the screen.
struct ScanUploadProgress: Equatable, Sendable {
    var phase: ScanUploadPhase
    /// Bytes the instance holds, with those of files on their way.
    var sentBytes: Int64
    var totalBytes: Int64
    var filesLeft: Int

    var fraction: Double {
        totalBytes > 0 ? min(max(Double(sentBytes) / Double(totalBytes), 0), 1) : 0
    }
}
