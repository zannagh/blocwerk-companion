import Foundation

/// One line of `frames.jsonl`: everything known about one video frame.
struct FrameRecord: Codable, Equatable, Sendable {
    var index: Int
    var timestamp: TimeInterval
    var videoTime: TimeInterval
    var segment: Int
    var pose: [Float]
    var intrinsics: CameraIntrinsics
    var exposure: ExposureInfo
    var camera: CameraState?
    var trackingState: String
    /// Present on the frames where depth was sampled.
    var depth: DepthReference?
}
