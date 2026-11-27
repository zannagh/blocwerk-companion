import RealityKit
import simd

enum WallBoxEdge {
    static let thickness: Float = 0.012

    /// A thin bar from one corner to the next.
    @MainActor
    static func entity(from start: SIMD3<Float>, to end: SIMD3<Float>, material: some Material) -> ModelEntity {
        let length = simd_distance(start, end)
        let bar = ModelEntity(
            mesh: .generateBox(width: length, height: thickness, depth: thickness),
            materials: [material])
        bar.position = (start + end) / 2
        if length > 0 {
            bar.orientation = simd_quatf(from: SIMD3<Float>(1, 0, 0), to: (end - start) / length)
        }
        return bar
    }
}
