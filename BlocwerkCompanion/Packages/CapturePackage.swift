import Foundation

struct CapturePackage: Identifiable, Equatable, Sendable {
    var url: URL
    var byteCount: Int64
    var startedAt: Date?
    /// Nil when the manifest is missing or unreadable.
    var frameCount: Int?
    /// False for a recording that was never closed.
    var isComplete = false

    var id: URL { url }
    var name: String { url.lastPathComponent }
}
