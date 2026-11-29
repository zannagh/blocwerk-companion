import simd

/// One usable view of a surfel: in range and not too flat.
struct ViewSample: Equatable, Sendable {
    /// The view bin, for the manifest's coverage report.
    var bin: ViewBins
    /// Unit vector from the surfel to the camera.
    var direction: SIMD3<Float>
    /// Cosine of the angle between the view and the surfel's normal.
    var cosine: Float
    /// Metres.
    var distance: Float

    /// Millimetres of surface per image pixel along the surface's steepest direction: the
    /// distance over the focal length, stretched by how obliquely the surface is seen.
    func millimetresPerPixel(focalLength: Float) -> Float {
        distance * 1000 / focalLength / max(cosine, 0.2)
    }

    /// Sees a downward surface from below, or steeply enough to see its underside.
    var seesUnderside: Bool {
        bin.contains(.lookingUp) || cosine >= CoverageRules.undersideCosine
    }
}
