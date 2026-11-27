import Foundation

/// Everything kept from one AR frame, so the frame itself can be released at once.
struct FrameSample: Sendable {
    var timestamp: TimeInterval
    var image: CameraImage
    var intrinsics: CameraIntrinsics
    var pose: [Float]
    var exposure: ExposureInfo
    var camera: CameraState?
    var trackingState: String
    var depth: DepthSample?
}
