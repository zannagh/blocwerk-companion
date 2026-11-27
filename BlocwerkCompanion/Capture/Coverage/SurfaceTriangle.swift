import simd

struct SurfaceTriangle: Equatable, Sendable {
    var a: SIMD3<Float>
    var b: SIMD3<Float>
    var c: SIMD3<Float>

    var normal: SIMD3<Float> {
        let cross = simd_cross(b - a, c - a)
        let length = simd_length(cross)
        return length > 0 ? cross / length : .zero
    }

    var area: Float {
        simd_length(simd_cross(b - a, c - a)) / 2
    }

    /// Splits the triangle into pieces no longer than `spacing` and returns one sample each,
    /// so a large triangle covers all patches it crosses.
    func samples(spacing: Float) -> [SurfaceSample] {
        let total = area
        guard total > 0 else {
            return []
        }
        let longest = max(simd_distance(a, b), simd_distance(b, c), simd_distance(c, a))
        let steps = max(Int((longest / spacing).rounded(.up)), 1)
        let pieceArea = total / Float(steps * steps)
        let n = normal
        var result: [SurfaceSample] = []
        result.reserveCapacity(steps * steps)
        // Sub-triangle centroids of a regular split: steps² pieces of equal area.
        let s = Float(steps)
        for i in 0..<steps {
            for j in 0..<(steps - i) {
                let (fi, fj) = (Float(i), Float(j))
                result.append(sample(u: (fi + 1 / 3) / s, v: (fj + 1 / 3) / s, normal: n, area: pieceArea))
                if j < steps - i - 1 {
                    result.append(sample(u: (fi + 2 / 3) / s, v: (fj + 2 / 3) / s, normal: n, area: pieceArea))
                }
            }
        }
        return result
    }

    private func sample(u: Float, v: Float, normal: SIMD3<Float>, area: Float) -> SurfaceSample {
        SurfaceSample(position: a + (b - a) * u + (c - a) * v, normal: normal, area: area)
    }
}
