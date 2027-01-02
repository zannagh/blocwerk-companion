import simd

/// Whether a mesh and what was added to it are one closed body.
enum ClosedBody {
    /// Every edge has one triangle on each side, which turn the same way, and the body is not inside out.
    static func holds(_ mesh: HoldMesh, _ added: HoldMesh) -> Bool {
        var all = mesh
        all.append(added)
        let places = MeshPieces.places(of: all.positions)
        var uses: [SIMD2<Int>: Int] = [:]
        for triangle in 0..<all.triangleCount {
            let corners = (0..<3).map { places[Int(all.indices[triangle * 3 + $0])] }
            guard corners[0] != corners[1], corners[1] != corners[2], corners[2] != corners[0] else {
                continue
            }
            for corner in 0..<3 {
                uses[SIMD2(corners[corner], corners[(corner + 1) % 3]), default: 0] += 1
            }
        }
        return uses.allSatisfy { $0.value == 1 && uses[SIMD2($0.key.y, $0.key.x)] == 1 } && all.volume > 0
    }
}
