import simd

struct Ray: Equatable, Sendable {
    var origin: SIMD3<Float>
    var direction: SIMD3<Float>

    /// Where the ray meets the plane, or nil when it runs parallel to it or points away.
    func intersect(planePoint: SIMD3<Float>, normal: SIMD3<Float>) -> SIMD3<Float>? {
        let denominator = simd_dot(direction, normal)
        guard abs(denominator) > 1e-6 else {
            return nil
        }
        let distance = simd_dot(planePoint - origin, normal) / denominator
        return distance > 0 ? origin + direction * distance : nil
    }
}
