import Foundation

/// Free space and the recording time left, as shown on the capture screen.
struct StorageStatus: Equatable, Sendable {
    var freeBytes: Int64
    var remainingDuration: TimeInterval
    /// Whether there is enough space to start a new recording.
    var canStart: Bool
}
