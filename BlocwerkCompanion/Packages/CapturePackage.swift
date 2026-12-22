import Foundation

struct CapturePackage: Identifiable, Equatable, Sendable {
    var url: URL
    var byteCount: Int64
    /// The manifest's scan id; nil when the manifest is missing or unreadable.
    var scanId: UUID?
    var startedAt: Date?
    /// Nil when the manifest is missing or unreadable.
    var frameCount: Int?
    /// False for a recording that was never closed.
    var isComplete = false
    /// Set for an interrupted recording that was finalised later.
    var recovery: RecoveryInfo?
    /// Nil for a scan of an older version, or recorded with nobody signed in.
    var owner: ScanOwner?

    var id: URL { url }
    var name: String { url.lastPathComponent }
}
