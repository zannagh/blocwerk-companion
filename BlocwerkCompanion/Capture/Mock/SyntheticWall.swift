import simd

/// A home wall for the mock scan: 4 m wide, 3 m high, a 30° overhang panel on the right and
/// hold-like bumps, standing on a mat floor. ARKit world coordinates: the wall's base line runs
/// along x at z = -2, the climber stands at +z.
struct SyntheticWall: Sendable {
    static let overhangDegrees: Float = 30
    static let kink: Float = 0.6
    static let overhangStart: Float = 1.2
    static let plywood = SIMD3<Float>(0.80, 0.66, 0.47)

    var triangles: [ColoredTriangle]
    /// The box a climber would mark: the base line and the full height.
    var box: WallBox

    static func home() -> SyntheticWall {
        var builder = SyntheticWallBuilder()
        let lean = (3 - overhangStart) * tan(overhangDegrees * .pi / 180)
        let wood = plywood
        builder.quad([-2, 0, -2], [kink, 0, -2], [kink, 3, -2], [-2, 3, -2], color: wood, isPlywood: true)
        builder.quad([kink, 0, -2], [2, 0, -2], [2, overhangStart, -2], [kink, overhangStart, -2], color: wood, isPlywood: true)
        builder.quad(
            [kink, overhangStart, -2], [2, overhangStart, -2], [2, 3, -2 + lean], [kink, 3, -2 + lean],
            color: wood * 0.94, isPlywood: true)
        // The overhang's side walls are drawn, but the camera path does not walk round to them.
        builder.quad(
            [kink, overhangStart, -2], [kink, 3, -2 + lean], [kink, 3, -2], [kink, 3, -2],
            color: wood * 0.8, isWall: false)
        builder.quad(
            [2, overhangStart, -2], [2, 3, -2], [2, 3, -2 + lean], [2, 3, -2 + lean],
            color: wood * 0.8, isWall: false)
        builder.quad([-3, 0, -2.6], [-3, 0, 1.5], [3, 0, 1.5], [3, 0, -2.6], color: [0.22, 0.25, 0.32], isWall: false)
        SyntheticHolds.add(to: &builder, overhangLean: lean)
        let box = WallBox(floorStart: [-2, 0, -2], floorEnd: [2, 0, -2], height: 3, front: 1.3)
        return SyntheticWall(triangles: builder.triangles.filter { $0.triangle.area > 0 }, box: box)
    }

    /// The wall surface as coverage samples.
    func surfaceSamples(spacing: Float = 0.05) -> [SurfaceSample] {
        triangles.filter(\.isWall).flatMap { $0.triangle.samples(spacing: spacing) }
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

    /// The geometry as a mesh for the package, classified like ARKit: 1 wall, 2 floor.
    var mesh: MeshSnapshot {
        var mesh = MeshSnapshot()
        for item in triangles {
            let t = item.triangle
            mesh.append(vertices: [t.a, t.b, t.c], indices: [0, 1, 2], classifications: [item.isWall ? 1 : 2])
        }
        return mesh
    }
}
