import CoreGraphics

/// A word with its place on a floor.
struct GymMapWord: Equatable, Sendable {
    let groups: [GymMapTextGroup]
    /// Its middle, on the floor.
    let spot: CGPoint
    /// Half its width and height on the screen.
    let half: CGSize
    /// The section it has to stay inside; nil for a floor's label and for a pill sticking out over its section.
    var ring: [CGPoint]?
    var isLoose = false
    /// A section's pill fades with the zoom; a floor's label does not.
    var fades = false

    var lines: [GymMapText] { groups.flatMap(\.lines) }

    func box(in viewport: GymMapViewport) -> CGRect {
        let at = viewport.screen(spot)
        return CGRect(x: at.x - half.width, y: at.y - half.height, width: half.width * 2, height: half.height * 2)
    }
}
