import CoreGraphics

/// Where the magnifier is: the pressed point as a fraction of the photo, and the finger in the viewer's space.
struct PanelLensPoint: Equatable {
    /// 0…1 across and down the photo.
    let fraction: CGPoint
    /// The finger, in the viewer's coordinates (the lens floats above it).
    let location: CGPoint
}
