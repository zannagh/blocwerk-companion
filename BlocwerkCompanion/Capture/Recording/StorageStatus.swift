import Foundation

/// Free space and the note near a limit, as shown on the capture screen.
struct StorageStatus: Equatable, Sendable {
    var freeBytes: Int64
    /// Whether there is enough space to start a new recording.
    var canStart: Bool
    /// Set only near a limit.
    var note: CaptureLimitNote?
}
