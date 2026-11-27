import simd

/// A triangle of the synthetic wall with its colour.
struct ColoredTriangle: Equatable, Sendable {
    var triangle: SurfaceTriangle
    /// Linear RGB, 0...1.
    var color: SIMD3<Float>
    /// Plywood gets a T-nut grid and grain in the rendered video.
    var isPlywood = false
    /// Floor and mats are drawn, but are not wall.
    var isWall = true
    /// Takes its colour from a texture of the scene instead.
    var texture: TextureRef?
}
