/// Where a triangle takes its colour from a texture: which one, and the corners' coordinates.
struct TextureRef: Equatable, Sendable {
    var index: Int
    var a: SIMD2<Float>
    var b: SIMD2<Float>
    var c: SIMD2<Float>
}
