import Foundation

/// One video frame.
struct FrameEntry: Codable, Equatable, Sendable {
    /// Session time.
    var t: TimeInterval
    var segment: Int
    /// 4×4 camera-to-world, column-major.
    var pose: [Float]
    var intrinsics: FrameIntrinsics
    /// `normal`, `limited` or `notAvailable`.
    var tracking: String
    /// The camera's settings at this frame, to check the lock held.
    var camera: CameraState?
}
