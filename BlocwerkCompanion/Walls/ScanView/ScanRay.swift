import simd

/// A ray in the wall's world (mm).
struct ScanRay: Sendable {
    let origin: SIMD3<Double>
    /// Length 1 for a photo ray.
    let direction: SIMD3<Double>

    func at(_ distance: Double) -> SIMD3<Double> {
        origin + direction * distance
    }
}
