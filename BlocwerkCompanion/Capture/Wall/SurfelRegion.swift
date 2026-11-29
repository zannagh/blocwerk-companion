import simd

/// A planar region of surfels with its totals.
struct SurfelRegion: Sendable {
    var keys: [SurfelKey]
    var area: Float = 0
    /// Area-weighted mean normal, unit length.
    var normal = SIMD3<Float>(0, 0, 1)
    var centre = SIMD3<Float>.zero
    var lowest: Float = .infinity
    var highest: Float = -.infinity

    init(keys: [SurfelKey], surfels: [SurfelKey: Surfel]) {
        self.keys = keys
        var normalSum = SIMD3<Float>.zero
        var centreSum = SIMD3<Float>.zero
        for surfel in keys.compactMap({ surfels[$0] }) {
            area += surfel.area
            normalSum += surfel.normal * surfel.area
            centreSum += surfel.centre * surfel.area
            lowest = min(lowest, surfel.centre.y)
            highest = max(highest, surfel.centre.y)
        }
        if area > 0 {
            centre = centreSum / area
        }
        if simd_length(normalSum) > 0 {
            normal = simd_normalize(normalSum)
        }
    }

    var facesUp: Bool {
        normal.y > WallRules.facingUpAbove
    }

    /// A roof or the ceiling.
    var isHorizontalDown: Bool {
        normal.y < WallRules.horizontalBelow
    }
}
