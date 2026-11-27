/// The numbers of the coverage helper (capture design, section 1).
enum CoverageRules {
    static let patchSize: Float = 0.1
    /// A view counts at this distance in metres.
    static let distance: ClosedRange<Float> = 0.5...2.0
    /// Larger angles between the surface normal and the view count as no view.
    static let maximumIncidenceDegrees: Float = 65
    /// Below this the view is frontal; above it oblique.
    static let frontalDegrees: Float = 25
    static let greenViewCount = 4
    static let greenObliqueBins = 2
    /// A normal with less height than this faces down.
    static let facingDownBelow: Float = -0.25
    /// A view looks up at a patch when the camera is at least this far below the patch's
    /// horizontal, seen from the patch.
    static let lookingUpDegrees: Float = 20
    /// Samples lower than this above the floor are floor, not wall.
    static let floorMargin: Float = 0.05
    /// Upward surfaces lower than this are mats or the floor.
    static let matHeight: Float = 0.6
    static let matNormal: Float = 0.8
    /// A frame counts as a new view after the camera moved this far or turned this much.
    static let newViewMetres: Float = 0.12
    static let newViewDegrees: Float = 8
    /// Finishing is suggested from this share of green area.
    static let finishFraction: Float = 0.9
}
