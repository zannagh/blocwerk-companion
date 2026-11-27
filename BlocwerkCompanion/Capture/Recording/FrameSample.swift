import Foundation

/// Everything kept from one AR frame, so the frame itself can be released at once.
struct FrameSample: Sendable {
    var timestamp: TimeInterval
    var image: CameraImage
    var intrinsics: CameraIntrinsics
    var pose: [Float]
    /// `normal`, `limited` or `notAvailable`.
    var tracking: String
    var camera: CameraState?
    var depth: DepthSample?
}
