import simd

/// Gathers surface samples into world-space surfels.
enum SurfelBuilder {
    static func surfels(from samples: [SurfaceSample]) -> [SurfelKey: Surfel] {
        var sums: [SurfelKey: (position: SIMD3<Float>, normal: SIMD3<Float>, area: Float)] = [:]
        for sample in samples {
            let key = SurfelKey(sample.position)
            var sum = sums[key] ?? (.zero, .zero, 0)
            sum.position += sample.position * sample.area
            sum.normal += sample.normal * sample.area
            sum.area += sample.area
            sums[key] = sum
        }
        var result: [SurfelKey: Surfel] = [:]
        for (key, sum) in sums where sum.area > 0 && simd_length(sum.normal) > 0 {
            result[key] = Surfel(
                key: key, centre: sum.position / sum.area, normal: simd_normalize(sum.normal), area: sum.area)
        }
        return result
    }
}
