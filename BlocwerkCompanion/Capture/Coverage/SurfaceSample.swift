import simd

/// A small piece of reconstructed surface: from the ARKit mesh on a phone, from geometry in the
/// mock scan.
struct SurfaceSample: Equatable, Sendable {
    var position: SIMD3<Float>
    /// Unit length, pointing out of the surface.
    var normal: SIMD3<Float>
    /// Square metres.
    var area: Float
}
