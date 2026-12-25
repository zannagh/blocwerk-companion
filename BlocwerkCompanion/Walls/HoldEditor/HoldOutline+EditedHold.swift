import SwiftUI

/// The outline of a hold as the editor holds it, on a photo shown at `size`: its own outline when it has one, else its
/// circle (an ellipse on a photo that is not square). Pocket holes are rings of their own: fill or cut it even-odd.
extension HoldOutline {
    static func path(_ hold: EditedHold, in size: CGSize) -> Path {
        path(x: hold.x, y: hold.y, radius: hold.radius, shape: hold.shapePoints, holes: hold.outline.holes, isFoot: hold.isFoot, in: size)
    }

    /// Without the holes: a tap in one still means the hold.
    static func outer(_ hold: EditedHold, in size: CGSize) -> Path {
        path(x: hold.x, y: hold.y, radius: hold.radius, shape: hold.shapePoints, isFoot: hold.isFoot, in: size)
    }

    static func path(
        x: Double, y: Double, radius: Double, shape: [DocumentPoint]?, holes: [[DocumentPoint]]? = nil, isFoot: Bool = false,
        in size: CGSize
    ) -> Path {
        let centre = CGPoint(x: x * size.width, y: y * size.height)
        if let outline = shape, outline.count >= 3 {
            var path = Path()
            for ring in [outline] + (holes ?? []) {
                path.addLines(ring.map { CGPoint(x: centre.x + $0.dx * size.width, y: centre.y + $0.dy * size.height) })
                path.closeSubpath()
            }
            return path
        }
        let half = CGSize(width: radius * size.width, height: radius * size.height)
        let box = CGRect(x: centre.x - half.width, y: centre.y - half.height, width: half.width * 2, height: half.height * 2)
        return isFoot ? Path(roundedRect: box, cornerRadius: 2) : Path(ellipseIn: box)
    }

    /// The dashes of a hold's outline: a virtual one's as the wall draws them (its unit is 1 of a 100 x 100 view box over
    /// the photo), else those of a new one; none for the others.
    static func dash(_ hold: EditedHold, in size: CGSize) -> [CGFloat] {
        let unit = (size.width + size.height) / 200
        return hold.isVirtual ? [0.6 * unit, 0.4 * unit] : hold.isNew ? [5, 3] : []
    }

    /// The box around the hold in photo points, 0..1.
    static func box(_ hold: EditedHold) -> CGRect {
        path(hold, in: CGSize(width: 1, height: 1)).boundingRect
    }
}
