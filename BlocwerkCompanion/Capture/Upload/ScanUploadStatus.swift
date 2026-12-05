import Foundation

/// Where an upload of a scan stands, kept across launches.
enum ScanUploadStatus: Codable, Equatable, Sendable {
    /// Sending, or to be sent again when the app opens.
    case uploading
    /// Stopped by the reader or by a refusal; `message` says why. Goes on only when the reader asks.
    case stopped(message: String)
    /// The instance has the whole scan.
    case received(at: Date)

    var isReceived: Bool {
        if case .received = self {
            return true
        }
        return false
    }
}
