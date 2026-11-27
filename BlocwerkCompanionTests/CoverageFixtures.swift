import simd
@testable import Blocwerk

enum CoverageFixtures {
    /// 2 m wide, 1 m high, at z = -2, facing +z.
    static let box = WallBox(floorStart: [0, 0, -2], floorEnd: [2, 0, -2], height: 1)

    static let intrinsics = CameraIntrinsics(fx: 500, fy: 500, cx: 320, cy: 240, width: 640, height: 480)

    /// A vertical wall surface filling the box.
    static func wallSamples() -> [SurfaceSample] {
        let corners: [SIMD3<Float>] = [[0, 0, -2], [2, 0, -2], [2, 1, -2], [0, 1, -2]]
        return [
            SurfaceTriangle(a: corners[0], b: corners[1], c: corners[2]),
            SurfaceTriangle(a: corners[0], b: corners[2], c: corners[3]),
        ].flatMap { $0.samples(spacing: 0.05) }
    }

    /// A camera at `position` looking at `target`.
    static func camera(at position: SIMD3<Float>, lookingAt target: SIMD3<Float>) -> CoverageCamera {
        let back = simd_normalize(position - target)
        let right = simd_normalize(simd_cross([0, 1, 0], back))
        let up = simd_cross(back, right)
        let transform = simd_float4x4(columns: (
            SIMD4(right, 0), SIMD4(up, 0), SIMD4(back, 0), SIMD4(position, 1)))
        return CoverageCamera(transform: transform, intrinsics: intrinsics)
    }
}
