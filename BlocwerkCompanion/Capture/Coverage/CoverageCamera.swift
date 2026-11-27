import simd

/// A camera pose with its intrinsics, enough to say where a point shows up in the image.
struct CoverageCamera: Equatable, Sendable {
    /// Camera to world; the camera looks down -Z with +Y up (ARKit).
    var transform: simd_float4x4 {
        didSet {
            view = transform.inverse
        }
    }
    var intrinsics: CameraIntrinsics
    /// World to camera, kept with the transform so projecting many points inverts it once.
    private(set) var view: simd_float4x4

    init(transform: simd_float4x4, intrinsics: CameraIntrinsics) {
        self.transform = transform
        self.intrinsics = intrinsics
        view = transform.inverse
    }

    var position: SIMD3<Float> {
        SIMD3<Float>(transform.columns.3.x, transform.columns.3.y, transform.columns.3.z)
    }

    /// Viewing direction in world space.
    var forward: SIMD3<Float> {
        -SIMD3<Float>(transform.columns.2.x, transform.columns.2.y, transform.columns.2.z)
    }

    /// Pixel position (origin top left, y down) and depth along the viewing axis, or nil when
    /// the point is behind the camera or outside the image.
    func project(_ point: SIMD3<Float>) -> ProjectedPoint? {
        let local = view * SIMD4<Float>(point, 1)
        let depth = -local.z
        guard depth > 0.01 else {
            return nil
        }
        let x = intrinsics.fx * local.x / depth + intrinsics.cx
        let y = intrinsics.cy - intrinsics.fy * local.y / depth
        guard x >= 0, y >= 0, x < Float(intrinsics.width), y < Float(intrinsics.height) else {
            return nil
        }
        return ProjectedPoint(pixel: SIMD2<Float>(x, y), depth: depth)
    }
}
