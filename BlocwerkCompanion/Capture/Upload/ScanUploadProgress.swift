import Foundation

/// What a scan upload reports to the screen.
struct ScanUploadProgress: Equatable, Sendable {
    var phase: ScanUploadPhase
    /// Bytes the instance holds, with those of files on their way.
    var sentBytes: Int64
    var totalBytes: Int64
    var filesLeft: Int
    /// Counts the reports of one run: reports come from several threads, so a newer one may arrive before an older
    /// one; the higher number is the newer.
    var sequence = 0

    var fraction: Double {
        totalBytes > 0 ? min(max(Double(sentBytes) / Double(totalBytes), 0), 1) : 0
    }
}
