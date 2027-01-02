@testable import Blocwerk
import Foundation
import simd
import Testing

/// Made-up shapes for closing, and what a closed body has to be.
enum HoldScanClosingShapes {
    static func dome() throws -> HoldMesh {
        let mesh = HoldScanShapes.wall { x, y in HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05) }
        return try #require(HoldCutter.cut(mesh, width: HoldScanShapes.width)).mesh
    }

    /// A dome with a round hole of 1 cm radius through it, down to the wall.
    static func boltHole() throws -> HoldMesh {
        let mesh = HoldScanShapes.wall { x, y in
            simd_length(SIMD2(x, y)) < 0.01 ? 0 : HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05)
        }
        // The middle is the hole, so the piece round it is cut without the cutter's search for the middle.
        let above = PlaneCutter.cut(mesh) { $0.z - HoldCutter.heights[0] }
        return above.keeping(triangles: try #require(MeshPieces.of(above).first))
    }

    /// A dome whose rim goes up and down between 4 and 9 mm.
    static func raggedRim() -> HoldMesh {
        let mesh = HoldScanShapes.wall { x, y in HoldScanShapes.dome(x, y, at: [0, 0], radius: 0.05) }
        let above = (0..<mesh.triangleCount).filter { triangle in
            mesh.corners(ofTriangle: triangle).allSatisfy { point in
                point.z > 0.004 + 0.005 * abs(sin(atan2(point.y, point.x) * 11))
            }
        }
        let cut = mesh.keeping(triangles: above)
        return cut.keeping(triangles: MeshPieces.of(cut)[0])
    }

    static func tetrahedron() -> HoldMesh {
        mesh([[0, 0, 0], [0.1, 0, 0], [0, 0.1, 0], [0, 0, 0.1]], [0, 2, 1, 0, 1, 3, 0, 3, 2, 1, 2, 3])
    }

    /// Three triangles on one edge.
    static func fin() -> HoldMesh {
        mesh(
            [[0, 0, 0.01], [0.1, 0, 0.01], [0, 0.1, 0.01], [0, -0.1, 0.01], [0, 0, 0.05]],
            [0, 1, 2, 1, 0, 3, 0, 1, 4])
    }

    static func joined(_ first: HoldMesh, _ second: HoldMesh) -> HoldMesh {
        var all = first
        let offset = UInt32(first.positions.count)
        all.positions += second.positions
        all.normals += second.normals
        all.textureCoordinates += second.textureCoordinates
        all.indices += second.indices.map { $0 + offset }
        return all
    }

    static func volume(_ mesh: HoldMesh) -> Float {
        (0..<mesh.triangleCount).reduce(0) { sum, triangle in
            let corners = mesh.corners(ofTriangle: triangle)
            return sum + simd_dot(corners[0], simd_cross(corners[1], corners[2])) / 6
        }
    }

    /// Every edge has two triangles that turn the same way, and the body is not inside out.
    static func expectClosedBody(
        _ measured: HoldMesh, _ closing: HoldMesh, location: SourceLocation = #_sourceLocation
    ) {
        let all = joined(measured, closing)
        let places = MeshPieces.places(of: all.positions)
        var uses: [SIMD2<Int>: Int] = [:]
        for triangle in 0..<all.triangleCount {
            let corners = (0..<3).map { places[Int(all.indices[triangle * 3 + $0])] }
            guard Set(corners).count == 3 else {
                continue
            }
            for corner in 0..<3 {
                uses[SIMD2(corners[corner], corners[(corner + 1) % 3]), default: 0] += 1
            }
        }
        #expect(uses.allSatisfy { $0.value == 1 && uses[SIMD2($0.key.y, $0.key.x)] == 1 }, sourceLocation: location)
        #expect(volume(all) > 0, sourceLocation: location)
    }

    private static func mesh(_ positions: [SIMD3<Float>], _ indices: [UInt32]) -> HoldMesh {
        var mesh = HoldMesh()
        mesh.positions = positions
        mesh.normals = positions.map { _ in [0, 0, 1] }
        mesh.textureCoordinates = positions.map { _ in .zero }
        mesh.indices = indices
        return mesh
    }
}
