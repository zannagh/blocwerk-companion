import Foundation

/// Written into the manifest of a package whose recording never closed (the app ended while
/// recording or paused) and that was finalised later from what was on disk. The server ignores
/// it, like every field it does not know.
struct RecoveryInfo: Codable, Equatable, Sendable {
    static let interrupted = "interrupted"

    var recoveredAt: Date
    var reason = Self.interrupted
    /// The mesh is only saved at Finish.
    var meshMissing: Bool
    /// Frames read from the frame journal.
    var framesFromJournal: Int
    /// Frames left out because their video piece is missing or ends before them.
    var framesDropped: Int
}
