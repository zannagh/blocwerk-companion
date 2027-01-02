@testable import Blocwerk
import Foundation
import simd

/// Made-up cut holds by number: humps on the wall, cut at some height, with a ragged rim, narrow bays, openings and an
/// overhang. The same number gives the same shape.
enum HoldScanRandomShapes {
    static func shape(_ number: Int) -> HoldMesh {
        var random = SeededGenerator(state: UInt64(number))
        let humps = (0..<Int.random(in: 1...4, using: &random)).map { _ in
            (middle: SIMD2<Float>.random(in: -0.04...0.04, using: &random),
             radius: Float.random(in: 0.015...0.05, using: &random))
        }
        let flat = HoldScanShapes.wall(steps: 22) { x, y in
            humps.map { HoldScanShapes.dome(x, y, at: $0.middle, radius: $0.radius) }.max() ?? 0
        }
        let height = Float.random(in: 0.002...0.01, using: &random)
        var mesh = PlaneCutter.cut(flat) { $0.z - height }
        mesh = without(mesh, random: &random)
        // Higher points are moved further sideways: a heightfield stays free of itself and gets overhangs.
        let lean = SIMD2<Float>.random(in: -1.5...1.5, using: &random)
        mesh.positions = mesh.positions.map { $0 + SIMD3(lean.x, lean.y, 0) * max(0, $0.z - height) }
        return mesh
    }

    /// Bays from the side, openings, and triangles gone here and there.
    private static func without(_ mesh: HoldMesh, random: inout SeededGenerator) -> HoldMesh {
        let bays = (0..<Int.random(in: 0...2, using: &random)).map { _ in
            Float.random(in: -.pi...Float.pi, using: &random)
        }
        let openings = (0..<Int.random(in: 0...3, using: &random)).map { _ in
            SIMD2<Float>.random(in: -0.03...0.03, using: &random)
        }
        let kept = (0..<mesh.triangleCount).filter { triangle in
            let middle = mesh.corners(ofTriangle: triangle).reduce(SIMD3.zero, +) / 3
            let place = SIMD2(middle.x, middle.y)
            let isInBay = bays.contains { angle in
                let way = SIMD2(cos(angle), sin(angle))
                let along = simd_dot(place, way)
                return along > 0.012 && abs(way.x * place.y - way.y * place.x) < 0.006
            }
            let isOpen = openings.contains { simd_distance($0, place) < 0.008 }
            return !isInBay && !isOpen && Float.random(in: 0...1, using: &random) > 0.01
        }
        let rest = mesh.keeping(triangles: kept)
        return rest.triangleCount == 0 ? rest : rest.keeping(triangles: MeshPieces.of(rest)[0])
    }

    /// Whether an edge of one triangle goes through another, looked for over all pairs, apart from the app's own check.
    static func passesThrough(_ added: HoldMesh, _ measured: HoldMesh) -> Bool {
        let others = (0..<measured.triangleCount).map { box(measured.corners(ofTriangle: $0)) }
        return (0..<added.triangleCount).contains { index in
            let first = box(added.corners(ofTriangle: index))
            return others.contains { other in
                !any(other.low .> first.high) && !any(other.high .< first.low)
                    && (goesThrough(first.corners, other.corners) || goesThrough(other.corners, first.corners))
            }
        }
    }

    private static func box(_ corners: [SIMD3<Float>]) -> (
        corners: [SIMD3<Float>], low: SIMD3<Float>, high: SIMD3<Float>
    ) {
        (corners, corners.reduce(corners[0]) { simd_min($0, $1) }, corners.reduce(corners[0]) { simd_max($0, $1) })
    }

    /// Clearly through: 0.05 mm on both sides and inside every edge, and not by a shared corner.
    private static func goesThrough(_ first: [SIMD3<Float>], _ second: [SIMD3<Float>]) -> Bool {
        let cross = simd_cross(second[1] - second[0], second[2] - second[0])
        guard simd_length(cross) > 0 else {
            return false
        }
        let normal = simd_normalize(cross)
        return (0..<3).contains { index in
            let (a, b) = (first[index], first[(index + 1) % 3])
            guard !second.contains(where: { simd_distance($0, a) < 1e-4 || simd_distance($0, b) < 1e-4 }) else {
                return false
            }
            let (above, below) = (simd_dot(a - second[0], normal), simd_dot(b - second[0], normal))
            guard above * below < 0, min(abs(above), abs(below)) > 5e-5 else {
                return false
            }
            let point = a + (b - a) * (above / (above - below))
            return (0..<3).allSatisfy { corner in
                let edge = second[(corner + 1) % 3] - second[corner]
                return simd_dot(simd_cross(normal, simd_normalize(edge)), point - second[corner]) > 5e-5
            }
        }
    }
}
