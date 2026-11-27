/// Pinhole intrinsics in pixels of the video frame.
struct FrameIntrinsics: Codable, Equatable, Sendable {
    var fx: Float
    var fy: Float
    var cx: Float
    var cy: Float

    init(_ intrinsics: CameraIntrinsics) {
        fx = intrinsics.fx
        fy = intrinsics.fy
        cx = intrinsics.cx
        cy = intrinsics.cy
    }
}
