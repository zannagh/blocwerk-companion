import simd

/// Moves a wall model (millimetres, z up, y into the wall) into the mock's ARKit world (metres,
/// y up, the climber at +z): the floor at y = 0, the first facet's base line at z = -2, centred.
struct ModelPlacement: Sendable {
    private var offset = SIMD3<Float>.zero

    init(_ facets: [ModelFiles.Facet]) {
        let origins = facets.map { Self.position($0.origin) }
        let lowest = origins.map(\.y).min() ?? 0
        let first = origins.first ?? .zero
        let left = origins.map(\.x).min() ?? 0
        let right = origins.map(\.x).max() ?? 0
        // Facet origins sit near their lower edges; the kickboard's bottom is about 6 cm lower.
        offset = SIMD3(-(left + right) / 2, -(lowest - 0.06), -2 - first.z)
    }

    func facet(_ facet: ModelFiles.Facet) -> ModelFacet {
        ModelFacet(
            id: facet.id, origin: Self.position(facet.origin) + offset,
            u: Self.direction(facet.u), v: Self.direction(facet.v), normal: Self.direction(facet.normal))
    }

    /// Millimetres to metres, (x, y, z) to (x, z, -y).
    static func position(_ values: [Float]) -> SIMD3<Float> {
        SIMD3(values[0], values[2], -values[1]) / 1000
    }

    static func direction(_ values: [Float]) -> SIMD3<Float> {
        simd_normalize(SIMD3(values[0], values[2], -values[1]))
    }
}
