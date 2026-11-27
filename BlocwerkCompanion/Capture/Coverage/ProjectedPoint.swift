struct ProjectedPoint: Equatable, Sendable {
    /// In pixels of the camera image, origin top left.
    var pixel: SIMD2<Float>
    /// Metres along the viewing axis.
    var depth: Float
}
