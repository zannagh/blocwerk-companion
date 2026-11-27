import simd

/// Pinhole projection at the size being rendered.
struct RasterLens {
    var fx: Float
    var fy: Float
    var cx: Float
    var cy: Float

    /// The camera's lens at another image size with the same horizontal field of view.
    init(_ intrinsics: CameraIntrinsics, width: Int, height: Int) {
        let scale = Float(width) / Float(intrinsics.width)
        let band = (Float(height) - Float(intrinsics.height) * scale) / 2
        fx = intrinsics.fx * scale
        fy = intrinsics.fy * scale
        cx = intrinsics.cx * scale
        cy = intrinsics.cy * scale + band
    }

    /// Screen x, y (origin top left) and 1 / depth.
    func project(_ point: SIMD3<Float>) -> SIMD3<Float> {
        let depth = -point.z
        return SIMD3(fx * point.x / depth + cx, cy - fy * point.y / depth, 1 / depth)
    }

    /// The camera-space point seen at a pixel at a depth.
    func unproject(x: Float, y: Float, depth: Float) -> SIMD3<Float> {
        SIMD3((x - cx) / fx * depth, -(y - cy) / fy * depth, -depth)
    }
}
