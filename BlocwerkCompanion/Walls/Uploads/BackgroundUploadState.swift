import Foundation

/// What the background transport keeps between delegate calls (always behind its lock).
struct BackgroundUploadState {
    var handler: (@Sendable (UploadEvent) -> Void)?
    var bodies: [Int: Data] = [:]
    var systemCompletion: SystemCompletion?
}
