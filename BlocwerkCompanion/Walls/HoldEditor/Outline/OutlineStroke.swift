import CoreGraphics
import Foundation

/// A finger painting on the picked hold, with the brush or the eraser: the outline as it was when the finger came down,
/// and the finger's way since. It works on the screen, where the brush has its size; the photo rests meanwhile.
struct OutlineStroke {
    /// Closer together than this, two spots of the finger's way paint the same.
    private static let step: CGFloat = 1

    let holdId: UUID
    let radius: CGFloat
    let subtracts: Bool
    private let viewport: StageViewport
    private let centre: CGPoint
    private let from: [CGPoint]
    private var dabs: [OutlineRaster.Dab]
    /// The hold's outline with the stroke so far; the old one while the stroke has not touched it.
    private(set) var outline: HoldShape
    private(set) var hasChanged = false
    /// Nothing sensible is left of the hold.
    private(set) var isEmpty = false
    private(set) var hasPainted = false

    init(on hold: EditedHold, in viewport: StageViewport, radius: CGFloat, subtracts: Bool, at finger: CGPoint) {
        holdId = hold.id
        outline = hold.outline
        self.radius = radius
        self.subtracts = subtracts
        self.viewport = viewport
        centre = CGPoint(x: hold.x, y: hold.y)
        // Of a smooth outline the curve is painted on, not the points it goes through.
        let drawn = OutlinePoints(hold).shape.points ?? []
        from = drawn.map { viewport.screen(CGPoint(x: hold.x + $0.dx, y: hold.y + $0.dy)) }
        dabs = [OutlineRaster.Dab(center: finger, radius: radius)]
    }

    /// Paints on to where the finger is now; the last sensible outline stays when this one is not.
    mutating func paint(to finger: CGPoint) {
        if let last = dabs.last, OutlineGeometry.distance(last.center, finger) >= Self.step {
            dabs.append(OutlineRaster.Dab(center: finger, radius: radius))
        } else if hasPainted {
            return
        }
        hasPainted = true
        guard let (painted, changed) = OutlineBrush.apply(dabs, to: from, subtracts: subtracts, within: viewport.frame) else {
            isEmpty = !hasChanged
            return
        }
        isEmpty = false
        guard changed else {
            return
        }
        hasChanged = true
        // On the photo's edge already, but for the last digit.
        outline = HoldShape(corners: painted.map { point in
            let spot = viewport.normalized(point)
            return DocumentPoint(dx: min(max(spot.x, 0), 1) - centre.x, dy: min(max(spot.y, 0), 1) - centre.y)
        })
    }
}
