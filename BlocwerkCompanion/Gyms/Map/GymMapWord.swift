import CoreGraphics

/// A word with its place on a floor.
struct GymMapWord: Equatable, Sendable {
    let lines: [GymMapText]
    /// Its middle, on the floor.
    let spot: CGPoint
    var isTurned = false
    /// Half its width and height on the screen.
    let half: CGSize
    /// The section it has to stay inside; nil for a floor's label.
    var ring: [CGPoint]?

    func box(in viewport: GymMapViewport) -> CGRect {
        let at = viewport.screen(spot)
        return CGRect(x: at.x - half.width, y: at.y - half.height, width: half.width * 2, height: half.height * 2)
    }
}
