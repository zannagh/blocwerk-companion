import Foundation
import simd

/// Picks the wall's main direction without asking: among surfaces facing the camera that are
/// near vertical or overhanging (up to about 53° from vertical), the direction whose area has
/// been in view longest. Its normal is laid level. A tap can pick another one.
enum ReferenceFinder {
    static let minimumArea: Float = 0.5
    private static let bucketDegrees: Float = 15

    /// Adds how long each direction's area was in view this frame.
    static func score(
        _ surfels: [SurfelKey: Surfel], camera: CoverageCamera, seconds: Float, into scores: inout [Int: Float]
    ) {
        for surfel in surfels.values where isCandidate(surfel, from: camera.position) {
            if camera.project(surfel.centre) != nil {
                scores[bucket(of: surfel.normal), default: 0] += surfel.area * seconds
            }
        }
    }

    /// The plane of the best-scored direction, from the surfels facing that way now.
    static func plane(scores: [Int: Float], surfels: [SurfelKey: Surfel], camera: SIMD3<Float>) -> ReferencePlane? {
        for (bucket, _) in scores.sorted(by: { $0.value > $1.value }) {
            if let plane = plane(bucket: bucket, surfels: surfels, camera: camera) {
                return plane
            }
        }
        return nil
    }

    /// From one look only: the largest such area facing the camera.
    static func find(in surfels: [SurfelKey: Surfel], camera: SIMD3<Float>) -> ReferencePlane? {
        var areas: [Int: Float] = [:]
        for surfel in surfels.values where isCandidate(surfel, from: camera) {
            areas[bucket(of: surfel.normal), default: 0] += surfel.area
        }
        return plane(scores: areas, surfels: surfels, camera: camera)
    }

    /// The plane of the surface at a tapped point, or nil when no surfel is near it.
    static func plane(at point: SIMD3<Float>, in surfels: [SurfelKey: Surfel]) -> ReferencePlane? {
        let nearest = surfels.values.min { simd_distance($0.centre, point) < simd_distance($1.centre, point) }
        guard let nearest, simd_distance(nearest.centre, point) < 0.3 else {
            return nil
        }
        return ReferencePlane(point: point, normal: nearest.normal)
    }

    private static func plane(bucket: Int, surfels: [SurfelKey: Surfel], camera: SIMD3<Float>) -> ReferencePlane? {
        var area: Float = 0
        var point = SIMD3<Float>.zero
        var normal = SIMD3<Float>.zero
        for surfel in surfels.values where isCandidate(surfel, from: camera) && self.bucket(of: surfel.normal) == bucket {
            area += surfel.area
            point += surfel.centre * surfel.area
            normal += surfel.normal * surfel.area
        }
        guard area >= minimumArea else {
            return nil
        }
        return ReferencePlane(point: point / area, normal: SIMD3(normal.x, 0, normal.z))
    }

    private static func isCandidate(_ surfel: Surfel, from camera: SIMD3<Float>) -> Bool {
        guard abs(surfel.normal.y) < 0.8 else {
            return false
        }
        let toCamera = camera - surfel.centre
        let distance = simd_length(toCamera)
        return distance < 5 && distance > 0 && simd_dot(toCamera / distance, surfel.normal) > 0.3
    }

    private static func bucket(of normal: SIMD3<Float>) -> Int {
        Int((atan2(normal.x, normal.z) * 180 / .pi / bucketDegrees).rounded(.down))
    }
}
