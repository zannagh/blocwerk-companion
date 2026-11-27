import Foundation

/// One video file of a segment.
struct VideoPiece: Codable, Equatable, Sendable {
    var file: String
    /// Session time of the file's first frame: frame time = startTime + time in the file.
    var startTime: TimeInterval
}
