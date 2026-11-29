/// Checks a point against a depth map of the same view, such as ARKit's scene depth: the point
/// is seen when the depth there matches and the confidence is at least medium.
///
/// The depth map and the camera image share the horizontal field of view. When their aspect
/// ratios differ (4K video is 16:9, scene depth 256×192 is 4:3), the image is the middle band
/// of the depth map. Not yet checked against a device recording.
struct DepthMapVisibility: VisibilityTesting {
    /// Metres along the viewing axis, row by row; 0 or less means no value.
    var depth: [Float]
    /// 0 low, 1 medium, 2 high; nil counts as high.
    var confidence: [UInt8]?
    var width: Int
    var height: Int
    /// Size of the camera image the projected pixels refer to.
    var imageWidth: Int
    var imageHeight: Int
    var minimumConfidence: UInt8 = 0

    func isVisible(_ point: ProjectedPoint) -> Bool {
        let scale = Float(width) / Float(imageWidth)
        let band = (Float(height) - Float(imageHeight) * scale) / 2
        let column = Int(point.pixel.x * scale)
        let row = Int(point.pixel.y * scale + band)
        guard column >= 0, row >= 0, column < width, row < height else {
            return false
        }
        let index = row * width + column
        if let confidence, confidence[index] < minimumConfidence {
            return false
        }
        let measured = depth[index]
        guard measured > 0 else {
            return false
        }
        // LiDAR depth is coarse, and the pose drifts against the mesh over a long recording: 10 cm
        // plus 5 % of the distance, at most 20 cm, so a climber on the wall (20–40 cm off it) still
        // hides what is behind them.
        return abs(measured - point.depth) <= min(0.10 + 0.05 * point.depth, 0.2)
    }
}
