import Foundation

/// A stretch of recording between start (or resume) and pause (or finish), with its own video.
/// Segments with the same `worldFrame` share one ARKit world origin; a segment after a failed
/// relocalisation gets a new one, and the server registers it to the others.
struct CaptureSegment: Codable, Equatable, Sendable {
    var id: Int
    var worldFrame: Int
    /// ARFrame timestamps of the first and last video frame.
    var start: TimeInterval
    var end: TimeInterval
    var frameCount = 0
    var video: VideoInfo?
    /// What could be locked when the segment started.
    var cameraLock: CameraLockInfo?
}
