import simd

/// The wall's main direction: a point on it and its normal, out of the wall. It orients the
/// side bins and the strip of the whole wall, and goes into the manifest.
struct ReferencePlane: Codable, Equatable, Sendable {
    var point: [Float]
    var normal: [Float]

    init(point: SIMD3<Float>, normal: SIMD3<Float>) {
        self.point = [point.x, point.y, point.z]
        let unit = simd_length(normal) > 0 ? simd_normalize(normal) : SIMD3<Float>(0, 0, 1)
        self.normal = [unit.x, unit.y, unit.z]
    }

    var origin: SIMD3<Float> {
        SIMD3(point[0], point[1], point[2])
    }

    var direction: SIMD3<Float> {
        SIMD3(normal[0], normal[1], normal[2])
    }

    /// Along the wall, left to right seen from the climber, horizontal.
    var right: SIMD3<Float> {
        let horizontal = simd_cross(SIMD3<Float>(0, 1, 0), direction)
        return simd_length(horizontal) > 1e-3 ? simd_normalize(horizontal) : SIMD3<Float>(1, 0, 0)
    }

    /// Position along the wall and height, in metres, for the strip.
    func project(_ point: SIMD3<Float>) -> SIMD2<Float> {
        SIMD2(simd_dot(point - origin, right), point.y)
    }
}
