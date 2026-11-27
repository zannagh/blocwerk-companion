import simd

/// One patch of wall surface that needs to be seen.
struct CoveragePatch: Equatable, Sendable {
    var key: PatchKey
    /// World position, the area-weighted mean of its samples.
    var centre: SIMD3<Float>
    /// Unit length, out of the surface.
    var normal: SIMD3<Float>
    /// Square metres.
    var area: Float
    /// Position along the wall and height above the floor, in metres: where it goes on the
    /// coverage strip.
    var wallPosition: SIMD2<Float>

    /// Faces the floor, like an overhang or the underside of a volume: needs a view from below.
    var facesDown: Bool {
        normal.y < CoverageRules.facingDownBelow
    }
}
