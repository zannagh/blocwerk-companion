import simd

struct RasterShade {
    /// Linear RGB, 0...1.
    var base: SIMD3<Float>
    var pattern: PlywoodPattern?
    var texture: ModelTexture?
}
