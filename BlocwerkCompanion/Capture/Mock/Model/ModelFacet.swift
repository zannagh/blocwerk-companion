import simd

/// One plane facet of a wall model, in ARKit world metres (y up, the climber at +z).
struct ModelFacet: Sendable {
    var id: String
    var origin: SIMD3<Float>
    /// Unit axes in the facet plane: `a` runs along `u`, `b` along `v`.
    var u: SIMD3<Float>
    var v: SIMD3<Float>
    /// Out of the wall.
    var normal: SIMD3<Float>

    func point(a: Float, b: Float) -> SIMD3<Float> {
        origin + u * a + v * b
    }
}
