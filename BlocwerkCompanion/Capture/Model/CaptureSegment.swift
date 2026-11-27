import Foundation

/// A stretch of recording with one world origin. The prototype writes exactly one.
struct CaptureSegment: Codable, Equatable, Sendable {
    var id: Int
    /// ARFrame timestamps of the first and last video frame.
    var start: TimeInterval
    var end: TimeInterval
}
