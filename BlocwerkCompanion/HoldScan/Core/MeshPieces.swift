import simd

/// The connected pieces of a mesh.
enum MeshPieces {
    /// The triangle numbers of each piece, the piece with most triangles first. Points at the same place count as one:
    /// a model has them twice where its texture is split.
    static func of(_ mesh: HoldMesh) -> [[Int]] {
        var parent = places(of: mesh.positions)
        for triangle in 0..<mesh.triangleCount {
            let first = root(of: Int(mesh.indices[triangle * 3]), in: &parent)
            for corner in 1...2 {
                let other = root(of: Int(mesh.indices[triangle * 3 + corner]), in: &parent)
                parent[other] = first
            }
        }
        var pieces: [Int: [Int]] = [:]
        for triangle in 0..<mesh.triangleCount {
            pieces[root(of: Int(mesh.indices[triangle * 3]), in: &parent), default: []].append(triangle)
        }
        return pieces.values.sorted { ($0.count, $1[0]) > ($1.count, $0[0]) }
    }

    /// For each point the first one at the same place.
    static func places(of positions: [SIMD3<Float>]) -> [Int] {
        var parent = Array(0..<positions.count)
        var byPlace: [SIMD3<Int32>: Int] = [:]
        for (index, position) in positions.enumerated() {
            // A point that is no number, or kilometres away, is at no place of another one.
            guard abs(position.x) < 1000, abs(position.y) < 1000, abs(position.z) < 1000 else {
                continue
            }
            // In steps of 0.02 mm.
            let place = SIMD3<Int32>((position * 50_000).rounded(.toNearestOrEven))
            if let same = byPlace[place] {
                parent[index] = same
            } else {
                byPlace[place] = index
            }
        }
        return parent
    }

    private static func root(of index: Int, in parent: inout [Int]) -> Int {
        var index = index
        while parent[index] != index {
            parent[index] = parent[parent[index]]
            index = parent[index]
        }
        return index
    }
}
