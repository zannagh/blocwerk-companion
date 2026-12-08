import Foundation

/// The end of a capture, as the summary shows it.
struct CaptureResult: Equatable, Sendable {
    /// Nil when nothing was recorded.
    var package: URL?
    var stats: RecordingStats
    var greenFraction: Float
    var isComplete: Bool
    var meshFaces: Int?
    var wallAngle: Int?
}
