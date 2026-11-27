import RealityKit
import simd

/// A home wall for the mock scan: 4 m wide, 3 m high, a 30° overhang panel on the right and
/// hold-like bumps, standing on a mat floor. ARKit world coordinates: the wall's base line runs
/// along x at z = -2, the climber stands at +z.
struct SyntheticWall: MockScene {
    static let overhangDegrees: Float = 30
    static let kink: Float = 0.6
    static let overhangStart: Float = 1.2
    static let plywood = SIMD3<Float>(0.80, 0.66, 0.47)

    var triangles: [ColoredTriangle]

    static func home() -> SyntheticWall {
        var builder = SyntheticWallBuilder()
        let lean = (3 - overhangStart) * tan(overhangDegrees * .pi / 180)
        let wood = plywood
        builder.quad([-2, 0, -2], [kink, 0, -2], [kink, 3, -2], [-2, 3, -2], color: wood, isPlywood: true)
        builder.quad([kink, 0, -2], [2, 0, -2], [2, overhangStart, -2], [kink, overhangStart, -2], color: wood, isPlywood: true)
        builder.quad(
            [kink, overhangStart, -2], [2, overhangStart, -2], [2, 3, -2 + lean], [kink, 3, -2 + lean],
            color: wood * 0.94, isPlywood: true)
        // The overhang's side walls.
        builder.quad(
            [kink, overhangStart, -2], [kink, 3, -2 + lean], [kink, 3, -2], [kink, 3, -2], color: wood * 0.8)
        builder.quad(
            [2, overhangStart, -2], [2, 3, -2], [2, 3, -2 + lean], [2, 3, -2 + lean], color: wood * 0.8)
        builder.quad([-3, 0, -2.6], [-3, 0, 1.5], [3, 0, 1.5], [3, 0, -2.6], color: [0.22, 0.25, 0.32], isWall: false)
        SyntheticHolds.add(to: &builder, overhangLean: lean)
        return SyntheticWall(triangles: builder.triangles.filter { $0.triangle.area > 0 })
    }

    var path: MockCameraPath {
        .standard()
    }

    var title: String {
        "synthetic wall"
    }

    var overview: simd_float4x4 {
        MockCameraPath.overview
    }

    @MainActor
    func makeEntity() -> Entity {
        let root = SyntheticWallEntity.make(self)
        root.addChild(SyntheticWallEntity.light())
        return root
    }
}
