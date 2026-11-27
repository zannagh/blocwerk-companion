import RealityKit
import simd

/// What the mock scan films. The synthetic wall is one; a model of a real wall loaded from a
/// mesh file with its textures (and later a splat) can be another, without changes elsewhere:
/// the geometry drives the revealed mesh, depth, coverage and the software-rendered video, the
/// entity is what RealityKit shows, the path is how the virtual camera moves.
protocol MockScene: Sendable {
    /// The scene's surfaces with colours; `isWall == false` marks floor.
    var triangles: [ColoredTriangle] { get }
    var path: MockCameraPath { get }
    /// What the badge on the screen calls it.
    var title: String { get }
    /// The textures the triangles refer to; none for a plain-coloured scene.
    var textures: [ModelTexture] { get }
    /// Where the camera waits before recording.
    var overview: simd_float4x4 { get }

    @MainActor
    func makeEntity() -> Entity
}

extension MockScene {
    var textures: [ModelTexture] {
        []
    }

    /// The nearest surface point along a ray, for taps on the mock view.
    func raycast(_ ray: Ray) -> SIMD3<Float>? {
        var nearest: Float = .infinity
        for item in triangles {
            if let distance = item.triangle.intersection(with: ray), distance < nearest {
                nearest = distance
            }
        }
        return nearest.isFinite ? ray.origin + ray.direction * nearest : nil
    }
}
