import simd
@testable import Blocwerk

enum CoverageFixtures {
    static let reference = ReferencePlane(point: [1, 0.5, -2], normal: [0, 0, 1])

    static let intrinsics = CameraIntrinsics(fx: 500, fy: 500, cx: 320, cy: 240, width: 640, height: 480)

    /// A vertical wall 2 m wide and 1 m high at z = -2, facing +z, cut like an ARKit mesh.
    static func wallMesh() -> MeshSnapshot {
        let corners: [SIMD3<Float>] = [[0, 0.001, -2], [2, 0.001, -2], [2, 1, -2], [0, 1, -2]]
        var mesh = MeshSnapshot()
        for triangle in [
            SurfaceTriangle(a: corners[0], b: corners[1], c: corners[2]),
            SurfaceTriangle(a: corners[0], b: corners[2], c: corners[3]),
        ] {
            for piece in triangle.split(spacing: 0.08) {
                mesh.append(vertices: [piece.a, piece.b, piece.c], indices: [0, 1, 2], classifications: [1])
            }
        }
        return mesh
    }

    static func wallSamples() -> [SurfaceSample] {
        MeshSurface.triangles(of: wallMesh()).flatMap { $0.samples(spacing: 0.05) }
    }

    /// A view from `degrees` to the side; `cosine` (to the surfel's normal) is set apart, so a
    /// test decides whether it sees an underside.
    static func view(degrees: Float, cosine: Float = 0.6, distance: Float = 1) -> ViewSample {
        let angle = degrees * .pi / 180
        let direction = SIMD3<Float>(sin(angle), 0, cos(angle))
        return ViewSample(bin: .frontal, direction: direction, cosine: cosine, distance: distance)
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
