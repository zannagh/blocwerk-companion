import SwiftUI

/// The outline of a hold as the editor holds it, on a photo shown at `size`: its own outline when it has one, else its
/// circle (an ellipse on a photo that is not square).
extension HoldOutline {
    static func path(_ hold: EditedHold, in size: CGSize) -> Path {
        path(x: hold.x, y: hold.y, radius: hold.radius, shape: hold.shapePoints, isFoot: hold.isFoot, in: size)
    }

    static func path(x: Double, y: Double, radius: Double, shape: [DocumentPoint]?, isFoot: Bool = false, in size: CGSize) -> Path {
        let centre = CGPoint(x: x * size.width, y: y * size.height)
        if let outline = shape, outline.count >= 3 {
            var path = Path()
            path.addLines(outline.map { CGPoint(x: centre.x + $0.dx * size.width, y: centre.y + $0.dy * size.height) })
            path.closeSubpath()
            return path
        }
        let half = CGSize(width: radius * size.width, height: radius * size.height)
        let box = CGRect(x: centre.x - half.width, y: centre.y - half.height, width: half.width * 2, height: half.height * 2)
        return isFoot ? Path(roundedRect: box, cornerRadius: 2) : Path(ellipseIn: box)
    }

    /// The box around the hold in photo points, 0..1.
    static func box(_ hold: EditedHold) -> CGRect {
        path(hold, in: CGSize(width: 1, height: 1)).boundingRect
    }
}
