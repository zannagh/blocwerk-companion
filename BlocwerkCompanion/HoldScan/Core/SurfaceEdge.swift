import Foundation
import simd

/// An edge between two triangles of a model.
struct SurfaceEdge: Sendable {
    /// The triangles on both sides.
    var first: Int
    var second: Int
    /// Metres.
    var length: Float
    var middle: SIMD3<Float>
    /// Degrees the surface turns there: above zero inward, as in a crease, below zero outward.
    var bend: Float

    /// All edges with a triangle on both sides. Points at the same place count as one: a model has them twice where its
    /// texture is split.
    static func all(in mesh: HoldMesh) -> [SurfaceEdge] {
        let places = MeshPieces.places(of: mesh.positions)
        var open: [SIMD2<Int>: Int] = [:]
        var edges: [SurfaceEdge] = []
        for triangle in 0..<mesh.triangleCount {
            let corners = (0..<3).map { places[Int(mesh.indices[triangle * 3 + $0])] }
            for corner in 0..<3 {
                let (from, to) = (corners[corner], corners[(corner + 1) % 3])
                guard from != to else {
                    continue
                }
                let key = SIMD2(min(from, to), max(from, to))
                guard let other = open.removeValue(forKey: key) else {
                    open[key] = triangle
                    continue
                }
                edges.append(SurfaceEdge(
                    first: other, second: triangle,
                    length: simd_distance(mesh.positions[from], mesh.positions[to]),
                    middle: (mesh.positions[from] + mesh.positions[to]) / 2,
                    bend: bend(in: mesh, from: other, to: triangle)))
            }
        }
        return edges
    }

    private static func bend(in mesh: HoldMesh, from first: Int, to second: Int) -> Float {
        let (a, b) = (mesh.corners(ofTriangle: first), mesh.corners(ofTriangle: second))
        let (up, other) = (simd_cross(a[1] - a[0], a[2] - a[0]), simd_cross(b[1] - b[0], b[2] - b[0]))
        guard simd_length(up) > 0, simd_length(other) > 0 else {
            return 0
        }
        let turn = acos(min(1, max(-1, simd_dot(simd_normalize(up), simd_normalize(other))))) * 180 / .pi
        // The next triangle rises out of the plane of this one: a crease.
        let way = (b[0] + b[1] + b[2] - a[0] - a[1] - a[2]) / 3
        return simd_dot(up, way) > 0 ? turn : -turn
    }
}
