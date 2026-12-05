import Foundation

/// Where a running scan upload is.
enum ScanUploadPhase: Equatable, Sendable {
    /// Asking the instance what it still needs.
    case starting
    case sending
    /// A call failed in a way that passes (no connection, a busy instance): waiting before the next try.
    case waiting(ScanUploadError)
    case committing
    /// The instance has the whole scan.
    case received
}
