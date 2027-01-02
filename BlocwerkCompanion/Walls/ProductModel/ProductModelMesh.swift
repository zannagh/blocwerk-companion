import CoreGraphics
import simd

/// A hold's shape as read from its file.
struct ProductModelMesh: Sendable {
    var positions: [SIMD3<Float>]
    /// Empty when the file has none.
    var normals: [SIMD3<Float>]
    /// Where on the picture each point is, rows counted from the top.
    var uvs: [SIMD2<Float>]
    var indices: [UInt32]
    /// The material's colour in linear light; white without one.
    var color: SIMD4<Float>
    var picture: CGImage?

    var low: SIMD3<Float> {
        positions.reduce(positions.first ?? .zero) { simd_min($0, $1) }
    }

    var high: SIMD3<Float> {
        positions.reduce(positions.first ?? .zero) { simd_max($0, $1) }
    }

    var size: SIMD3<Float> {
        high - low
    }
}
