import simd

/// The mesh triangles of one colour, worked out away from the main thread.
struct OverlayGeometry: Sendable {
    /// Lifts the colour off the surface it lies on.
    static let lift: Float = 0.01

    var status: CoverageStatus
    var positions: [SIMD3<Float>] = []
    var normals: [SIMD3<Float>] = []
    var indices: [UInt32] = []

    /// One entry per colour present; triangles without a surfel are left out.
    static func make(
        from triangles: [SurfaceTriangle], status: (SurfaceTriangle) -> CoverageStatus?
    ) -> [OverlayGeometry] {
        var groups = Dictionary(uniqueKeysWithValues: CoverageStatus.allCases.map { ($0, OverlayGeometry(status: $0)) })
        for triangle in triangles {
            guard let colour = status(triangle) else {
                continue
            }
            groups[colour]?.add(triangle)
        }
        return CoverageStatus.allCases.compactMap { groups[$0] }.filter { !$0.indices.isEmpty }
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
