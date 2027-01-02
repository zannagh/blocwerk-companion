import simd

/// The edges with a triangle on one side only, as rings. Points at the same place count as one: a model has them twice
/// where its texture is split.
struct OpenEdges {
    struct Loop {
        /// Numbers of the mesh's points, in the direction the triangles beside them turn.
        var points: [Int]
    }

    private(set) var loops: [Loop] = []
    /// All edges of the mesh, each as the two places it joins, lower one first.
    private(set) var edges: Set<SIMD2<Int>> = []
    /// For each point the first one at the same place.
    let places: [Int]

    init(_ mesh: HoldMesh) {
        places = MeshPieces.places(of: mesh.positions)
        var turns: [SIMD2<Int>: Int] = [:]
        for triangle in 0..<mesh.triangleCount {
            let corners = (0..<3).map { places[Int(mesh.indices[triangle * 3 + $0])] }
            guard corners[0] != corners[1], corners[1] != corners[2], corners[2] != corners[0] else {
                continue
            }
            for corner in 0..<3 {
                let (from, to) = (corners[corner], corners[(corner + 1) % 3])
                turns[SIMD2(from, to), default: 0] += 1
                edges.insert(SIMD2(min(from, to), max(from, to)))
            }
        }
        var next: [Int: [Int]] = [:]
        for (edge, count) in turns.sorted(by: { ($0.key.x, $0.key.y) < ($1.key.x, $1.key.y) }) {
            for _ in 0..<max(0, count - turns[SIMD2(edge.y, edge.x), default: 0]) {
                next[edge.x, default: []].append(edge.y)
            }
        }
        loops = Self.rings(next)
    }

    /// Follows the edges round. A ring that meets itself at a point is two rings.
    private static func rings(_ edges: [Int: [Int]]) -> [Loop] {
        var next = edges
        var rings: [Loop] = []
        for start in edges.keys.sorted() {
            var path: [Int] = []
            var seen: [Int: Int] = [:]
            var point = start
            while let following = next[point]?.popLast() {
                seen[point] = path.count
                path.append(point)
                point = following
                if let first = seen[point] {
                    rings.append(Loop(points: Array(path[first...])))
                    for gone in path[first...] {
                        seen[gone] = nil
                    }
                    path.removeSubrange(first...)
                }
            }
        }
        return rings
    }
}
