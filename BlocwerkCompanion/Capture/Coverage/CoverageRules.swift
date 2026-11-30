import Foundation

/// The numbers of the coverage helper (capture design, section 1 and the "no setup" amendment).
enum CoverageRules {
    /// Edge of a surfel cell in metres.
    static let surfelSize: Float = 0.1
    /// A view counts from this distance (LiDAR's near limit) up to the far one, in metres.
    static let distance: ClosedRange<Float> = 0.5...4.0
    /// Larger angles between the surface normal and the view count as no view.
    static let maximumIncidenceDegrees: Float = 70
    /// Below this the view is frontal; above it oblique (the manifest's view bins).
    static let frontalDegrees: Float = 25
    /// Green needs a second usable view at least this far from the sharp one, in degrees.
    static let secondViewDegrees: Float = 25
    /// A view within this angle of a downward surface's normal sees its underside, like a view
    /// from below does.
    static let undersideDegrees: Float = 45
    static let undersideCosine = cos(undersideDegrees * .pi / 180)
    /// A downward surface lower than this above the floor, in metres, cannot be filmed from
    /// below; it needs no view of its underside.
    static let undersideClearance: Float = 0.5
    /// A normal with less height than this faces down.
    static let facingDownBelow: Float = -0.25
    /// A view looks up at a surfel when the camera is at least this far below its horizontal.
    static let lookingUpDegrees: Float = 20
    /// Green needs a view at least this close: millimetres of surface per image pixel, nominal
    /// (distance over focal length, `ViewSample.millimetresPerPixel`). 10/17 mm is 17 px/cm, the
    /// 1x camera's 4K video (fx about 2550 px) from 1.5 m: holds resolve there. The old 2 mm was
    /// reached from about 5 m, so a far pass could turn cells green.
    static let greenMillimetresPerPixel: Float = 10.0 / 17.0
    /// A view only counts as sharp when the frame's expected motion blur, in pixels of the image,
    /// stays under this (the same limit as the amber ring, `MotionGuard.limit`).
    static let steadyBlurPixels: Float = MotionGuard.limit
    /// Finishing is suggested from this share of green area.
    static let finishFraction: Float = 0.9
}
