import Foundation

/// A stretch of recording between start (or resume) and pause (or finish). Its video is cut
/// into pieces of about a minute. All segments of a package share one ARKit origin.
struct CaptureSegment: Codable, Equatable, Sendable {
    var id: Int
    /// Session times of the first and last frame.
    var startTime: TimeInterval
    var endTime: TimeInterval
    var videos: [VideoPiece] = []
    /// What was locked when the segment started, with which settings could be locked.
    var exposureLock: ExposureLock?
}
