/// The numbers of the coverage helper (capture design, section 1 and the "no setup" amendment).
enum CoverageRules {
    /// Edge of a surfel cell in metres.
    static let surfelSize: Float = 0.1
    /// A view counts from this distance (LiDAR's near limit) up to the far one, in metres.
    static let distance: ClosedRange<Float> = 0.5...4.0
    /// Larger angles between the surface normal and the view count as no view.
    static let maximumIncidenceDegrees: Float = 65
    /// Below this the view is frontal; above it oblique.
    static let frontalDegrees: Float = 25
    static let greenObliqueBins = 2
    /// A normal with less height than this faces down.
    static let facingDownBelow: Float = -0.25
    /// A view looks up at a surfel when the camera is at least this far below its horizontal.
    static let lookingUpDegrees: Float = 20
    /// Green needs a view at least this sharp: millimetres of surface per image pixel. 1 mm
    /// is 4K video from about 2.9 m.
    static let greenMillimetresPerPixel: Float = 1.0
    /// Finishing is suggested from this share of green area.
    static let finishFraction: Float = 0.9
}
