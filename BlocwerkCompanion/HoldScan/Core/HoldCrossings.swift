import simd

/// Whether an added triangle passes through a measured one. Touching is allowed: along shared edges and corners, and
/// where one only reaches the other. Triangles that lie in one plane are not looked for.
struct HoldCrossings {
    /// Metres. Nearer than this to a plane or an edge is touching.
    private static let touching: Float = 0.00001
    /// Corners this near are the same one, as for the welding of the mesh.
    private static let same: Float = 0.00003
    private static let cellsAcross: Float = 64

    private struct Triangle {
        var corners: [SIMD3<Float>]
        var low: SIMD3<Float>
        var high: SIMD3<Float>

        init(_ corners: [SIMD3<Float>]) {
            self.corners = corners
            low = simd_min(simd_min(corners[0], corners[1]), corners[2])
            high = simd_max(simd_max(corners[0], corners[1]), corners[2])
        }
    }

    private let triangles: [Triangle]
    /// The measured triangles over each square of the wall.
    private var cells: [SIMD2<Int32>: [Int]] = [:]
    private var low = SIMD3<Float>(repeating: .infinity)
    private var high = SIMD3<Float>(repeating: -.infinity)
    private var cell: Float = 1

    static func exist(measured: HoldMesh, added: HoldMesh) -> Bool {
        let crossings = HoldCrossings(measured)
        return (0..<added.triangleCount).contains { crossings.isPassed(by: Triangle(added.corners(ofTriangle: $0))) }
    }

    private init(_ mesh: HoldMesh) {
        triangles = (0..<mesh.triangleCount).map { Triangle(mesh.corners(ofTriangle: $0)) }
        for triangle in triangles {
            (low, high) = (simd_min(low, triangle.low), simd_max(high, triangle.high))
        }
        cell = max((high - low).x, (high - low).y, 0.001) / Self.cellsAcross
        for (index, triangle) in triangles.enumerated() {
            for place in places(under: triangle) {
                cells[place, default: []].append(index)
            }
        }
    }

    private func places(under triangle: Triangle) -> [SIMD2<Int32>] {
        let from = simd_max(triangle.low, low) - low
        let to = simd_min(triangle.high, high) - low
        guard from.x <= to.x, from.y <= to.y else {
            return []
        }
        return (Int32(from.x / cell)...Int32(to.x / cell)).flatMap { x in
            (Int32(from.y / cell)...Int32(to.y / cell)).map { y in SIMD2(x, y) }
        }
    }

    private func isPassed(by added: Triangle) -> Bool {
        // The flat back lies below all that was measured, which spares nearly all of the work.
        guard added.high.z >= low.z, added.low.z <= high.z else {
            return false
        }
        var seen: Set<Int> = []
        return places(under: added).contains { place in
            (cells[place] ?? []).contains { index in
                let other = triangles[index]
                guard !any(other.low .> added.high), !any(other.high .< added.low), seen.insert(index).inserted else {
                    return false
                }
                return Self.pierces(added, other) || Self.pierces(other, added)
            }
        }
    }

    /// Whether an edge of the first that has no corner of the second goes through it.
    private static func pierces(_ first: Triangle, _ second: Triangle) -> Bool {
        let cross = simd_cross(second.corners[1] - second.corners[0], second.corners[2] - second.corners[0])
        guard simd_length(cross) > 0 else {
            return false
        }
        let normal = simd_normalize(cross)
        let isShared = first.corners.map { corner in second.corners.contains { simd_distance($0, corner) < same } }
        return (0..<3).contains { index in
            let next = (index + 1) % 3
            guard !isShared[index], !isShared[next] else {
                return false
            }
            let (a, b) = (first.corners[index], first.corners[next])
            let (above, below) = (simd_dot(a - second.corners[0], normal), simd_dot(b - second.corners[0], normal))
            guard above * below < 0, abs(above) > touching, abs(below) > touching else {
                return false
            }
            return isInside(a + (b - a) * (above / (above - below)), second, normal: normal)
        }
    }

    private static func isInside(_ point: SIMD3<Float>, _ triangle: Triangle, normal: SIMD3<Float>) -> Bool {
        (0..<3).allSatisfy { index in
            let start = triangle.corners[index]
            let edge = triangle.corners[(index + 1) % 3] - start
            return simd_dot(simd_cross(normal, simd_normalize(edge)), point - start) > touching
        }
    }
}
