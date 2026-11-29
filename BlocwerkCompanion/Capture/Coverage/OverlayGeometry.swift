import simd

/// The mesh triangles of one colour, worked out away from the main thread.
struct OverlayGeometry: Sendable {
    /// Lifts the colour off the surface it lies on.
    static let lift: Float = 0.01

    var tone: OverlayTone
    var positions: [SIMD3<Float>] = []
    var normals: [SIMD3<Float>] = []
    var indices: [UInt32] = []

    /// One entry per colour present.
    static func make(pairs: [(SurfaceTriangle, OverlayTone)]) -> [OverlayGeometry] {
        var groups = Dictionary(uniqueKeysWithValues: OverlayTone.all.map { ($0, OverlayGeometry(tone: $0)) })
        for (triangle, tone) in pairs {
            groups[tone]?.add(triangle)
        }
        return OverlayTone.all.compactMap { groups[$0] }.filter { !$0.indices.isEmpty }
    }

    private mutating func add(_ triangle: SurfaceTriangle) {
        let normal = triangle.normal
        let base = UInt32(positions.count)
        for corner in [triangle.a, triangle.b, triangle.c] {
            positions.append(corner + normal * Self.lift)
            normals.append(normal)
        }
        indices.append(contentsOf: [base, base + 1, base + 2])
    }
}
