import Foundation

/// The refusals one chunked file met since its last chunk went through, and how long to wait when the instance is
/// short of disk space: a 409 after which the instance's byte count did not move is that free-space refusal ("try again
/// later"), never a chunk sent from the wrong byte. It is waited out (30 seconds, 2 minutes, then every 5 minutes, or
/// what `Retry-After` says) and the upload stays where it is instead of stopping.
struct ScanChunkRefusals: Sendable {
    static let fullWaits: [Duration] = [.seconds(30), .seconds(120), .seconds(300)]
    /// The longest `Retry-After` taken as it is.
    static let longestRetryAfter = 3_600

    /// 409s in a row after which the instance's count had moved.
    var conflicts = 0
    /// Whole-file hashes refused (only the last chunk's 422 means that).
    var restarts = 0
    /// Middle chunks refused for their bytes (422): sent once more, cut out again.
    var badChunks = 0
    /// Free-space refusals in a row.
    var full = 0

    /// A chunk went through: the next one starts with a clean slate. A restart stays used.
    mutating func chunkSent() {
        conflicts = 0
        badChunks = 0
        full = 0
    }

    /// The wait before the next try after a free-space refusal.
    mutating func fullWait(retryAfter: Int?) -> Duration {
        defer { full += 1 }
        if let retryAfter, retryAfter > 0 {
            return .seconds(min(retryAfter, Self.longestRetryAfter))
        }
        return Self.fullWaits[min(full, Self.fullWaits.count - 1)]
    }
}
