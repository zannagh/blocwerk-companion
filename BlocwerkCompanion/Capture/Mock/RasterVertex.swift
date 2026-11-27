/// A corner on screen: x, y, 1 / depth, and its texture coordinate.
struct RasterVertex {
    var screen: SIMD3<Float>
    var uv: SIMD2<Float>
}
