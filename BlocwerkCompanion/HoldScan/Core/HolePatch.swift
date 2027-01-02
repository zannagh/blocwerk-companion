import simd

/// Fills an opening where it is, with the triangles of the smallest area between its points. That neither spikes nor
/// folds, and needs no plane to lie in.
struct HolePatch {
    /// A larger opening is not a hole, and the work grows with the third power of the points.
    static let mostPoints = 600

    static func closing(_ loop: OpenEdges.Loop, of mesh: HoldMesh, taken: Set<SIMD2<Int>>) -> HoldMesh? {
        // The hold's triangles run one way along the opening, the patch the other.
        let points = Array(loop.points.reversed())
        guard points.count >= 3, points.count <= mostPoints,
              let triangles = smallest(points, of: mesh, taken: taken)
        else {
            return nil
        }
        var patch = HoldMesh()
        patch.positions = points.map { mesh.positions[$0] }
        var normals = Array(repeating: SIMD3<Float>.zero, count: points.count)
        for triangle in triangles {
            let corners = [triangle.x, triangle.y, triangle.z]
            let (a, b, c) = (patch.positions[corners[0]], patch.positions[corners[1]], patch.positions[corners[2]])
            corners.forEach { normals[$0] += simd_cross(b - a, c - a) }
            patch.indices += corners.map { UInt32($0) }
        }
        patch.normals = normals.map { simd_length($0) > 0 ? simd_normalize($0) : [0, 0, 1] }
        patch.textureCoordinates = Array(repeating: .zero, count: points.count)
        return patch
    }

    /// The triangulation with the least area, built up from short runs of the ring to the whole of it. An edge across
    /// the opening must not be one the mesh has already: it would then have more than two triangles.
    private static func smallest(_ ring: [Int], of mesh: HoldMesh, taken: Set<SIMD2<Int>>) -> [SIMD3<Int>]? {
        let count = ring.count
        let points = ring.map { mesh.positions[$0] }
        var area = Array(repeating: Float.infinity, count: count * count)
        var split = Array(repeating: 0, count: count * count)
        for i in 0..<(count - 1) {
            area[i * count + i + 1] = 0
        }
        for length in 2..<count {
            for i in 0..<(count - length) {
                let k = i + length
                let isInside = length < count - 1
                guard !isInside || !taken.contains(SIMD2(min(ring[i], ring[k]), max(ring[i], ring[k]))) else {
                    continue
                }
                for j in (i + 1)..<k {
                    let sum = area[i * count + j] + area[j * count + k]
                        + simd_length(simd_cross(points[j] - points[i], points[k] - points[i]))
                    if sum < area[i * count + k] {
                        (area[i * count + k], split[i * count + k]) = (sum, j)
                    }
                }
            }
        }
        guard area[count - 1].isFinite else {
            return nil
        }
        var triangles: [SIMD3<Int>] = []
        var open = [(0, count - 1)]
        while let (i, k) = open.popLast() {
            let j = split[i * count + k]
            triangles.append(SIMD3(i, j, k))
            open += [(i, j), (j, k)].filter { $0.1 - $0.0 > 1 }
        }
        return triangles
    }
}
