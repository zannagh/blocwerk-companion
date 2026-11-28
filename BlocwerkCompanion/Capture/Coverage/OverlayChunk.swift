import simd

/// The coloured mesh of about one cubic metre. The main thread rebuilds a chunk's mesh only
/// when its fingerprint changes, so its work does not grow with the whole mesh.
struct OverlayChunk: Sendable {
    static let size: Float = 1

    var id: SIMD3<Int32>
    /// Changes when the chunk's triangles or their colours change.
    var fingerprint: Int
    var groups: [OverlayGeometry]

    static func make(
        from triangles: [SurfaceTriangle], status: (SurfaceTriangle) -> CoverageStatus?
    ) -> [OverlayChunk] {
        var buckets: [SIMD3<Int32>: [(SurfaceTriangle, CoverageStatus)]] = [:]
        for triangle in triangles {
            guard let colour = status(triangle) else {
                continue
            }
            let centre = (triangle.a + triangle.b + triangle.c) / 3
            let cell = (centre / size).rounded(.down)
            buckets[SIMD3(Int32(cell.x), Int32(cell.y), Int32(cell.z)), default: []].append((triangle, colour))
        }
        return buckets.map { id, items in
            var hasher = Hasher()
            hasher.combine(items.count)
            for (triangle, colour) in items {
                hasher.combine(colour)
                hasher.combine(triangle.a.x)
                hasher.combine(triangle.c.z)
            }
            let groups = OverlayGeometry.make(pairs: items)
            return OverlayChunk(id: id, fingerprint: hasher.finalize(), groups: groups)
        }
    }
}
