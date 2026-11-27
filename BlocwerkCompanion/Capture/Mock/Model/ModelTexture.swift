/// A facet texture, decoded and scaled down: BGRA pixels and the mask, with the facet-plane
/// area it covers in metres.
struct ModelTexture: Sendable {
    var width: Int
    var height: Int
    /// BGRA, row 0 at the top (`bMax`).
    var pixels: [UInt32]
    /// One byte per pixel, 0 where the facet has no surface.
    var mask: [UInt8]
    var aRange: ClosedRange<Float>
    var bRange: ClosedRange<Float>

    /// Texture coordinates (0...1, v down) of a facet-plane point.
    func uv(a: Float, b: Float) -> SIMD2<Float> {
        SIMD2(
            (a - aRange.lowerBound) / (aRange.upperBound - aRange.lowerBound),
            (bRange.upperBound - b) / (bRange.upperBound - bRange.lowerBound))
    }

    func isSurface(_ uv: SIMD2<Float>) -> Bool {
        let column = Int(uv.x * Float(width))
        let row = Int(uv.y * Float(height))
        guard column >= 0, row >= 0, column < width, row < height else {
            return false
        }
        return mask[row * width + column] > 127
    }

    /// The colour at a texture coordinate, nearest pixel.
    func sample(_ uv: SIMD2<Float>) -> UInt32 {
        let column = min(max(Int(uv.x * Float(width)), 0), width - 1)
        let row = min(max(Int(uv.y * Float(height)), 0), height - 1)
        return pixels[row * width + column]
    }
}
