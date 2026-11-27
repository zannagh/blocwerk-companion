import Foundation
import simd

/// Picks the wall's main direction without asking: the largest surface facing the camera that
/// is no steeper than about 53° from vertical (steep overhangs count), its normal laid level.
/// A tap can pick another one.
enum ReferenceFinder {
    static let minimumArea: Float = 0.5
    private static let bucketDegrees: Float = 15

    static func find(in surfels: [SurfelKey: Surfel], camera: SIMD3<Float>) -> ReferencePlane? {
        var buckets: [Int: (area: Float, point: SIMD3<Float>, normal: SIMD3<Float>)] = [:]
        for surfel in surfels.values where abs(surfel.normal.y) < 0.8 {
            let toCamera = camera - surfel.centre
            let distance = simd_length(toCamera)
            guard distance < 5, simd_dot(toCamera / distance, surfel.normal) > 0.3 else {
                continue
            }
            let angle = atan2(surfel.normal.x, surfel.normal.z) * 180 / .pi
            let bucket = Int((angle / bucketDegrees).rounded(.down))
            var sum = buckets[bucket] ?? (0, .zero, .zero)
            sum.area += surfel.area
            sum.point += surfel.centre * surfel.area
            sum.normal += surfel.normal * surfel.area
            buckets[bucket] = sum
        }
        guard let best = buckets.values.max(by: { $0.area < $1.area }), best.area >= minimumArea else {
            return nil
        }
        let normal = SIMD3<Float>(best.normal.x, 0, best.normal.z)
        return ReferencePlane(point: best.point / best.area, normal: normal)
    }

    /// The plane of the surface at a tapped point, or nil when no surfel is near it.
    static func plane(at point: SIMD3<Float>, in surfels: [SurfelKey: Surfel]) -> ReferencePlane? {
        let nearest = surfels.values.min { simd_distance($0.centre, point) < simd_distance($1.centre, point) }
        guard let nearest, simd_distance(nearest.centre, point) < 0.3 else {
            return nil
        }
        return ReferencePlane(point: point, normal: nearest.normal)
    }
}
