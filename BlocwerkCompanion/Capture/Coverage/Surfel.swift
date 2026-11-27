import simd

/// A small piece of surface in world space, about 10 cm across, that needs to be seen.
struct Surfel: Equatable, Sendable {
    var key: SurfelKey
    /// World position, the area-weighted mean of its samples.
    var centre: SIMD3<Float>
    /// Unit length, out of the surface.
    var normal: SIMD3<Float>
    /// Square metres.
    var area: Float

    /// Faces the floor, like an overhang, a roof or the underside of a volume.
    var facesDown: Bool {
        normal.y < CoverageRules.facingDownBelow
    }
}
