import UIKit

/// The small wedge on a hold's outline that points the way it is pulled, as the web's `HoldPullGeometry.Notch`: its base
/// on the outline, its tip outside. Worked out in points on the screen, so it points the way seen there.
enum HoldPullNotch {
    static let size: CGFloat = 7

    /// One base corner, the tip and the other base corner on a photo shown at `photo`; nil without a direction.
    static func points(_ hold: EditedHold, in photo: CGSize) -> [CGPoint]? {
        guard let pull = hold.pull else {
            return nil
        }
        let way = CGPoint(x: pull.dx * photo.width, y: pull.dy * photo.height)
        let length = hypot(way.x, way.y)
        guard length > 1e-6, length.isFinite else {
            return nil
        }
        let ux = way.x / length, uy = way.y / length
        let reach = HoldOutlineReach.along(
            hold.shapePoints?.map { CGPoint(x: $0.dx * photo.width, y: $0.dy * photo.height) },
            half: CGSize(width: hold.radius * photo.width, height: hold.radius * photo.height), isFoot: hold.isFoot, ux: ux, uy: uy)
        let centre = CGPoint(x: hold.x * photo.width, y: hold.y * photo.height)
        let base = CGPoint(x: centre.x + ux * (reach - size * 0.25), y: centre.y + uy * (reach - size * 0.25))
        let tip = CGPoint(x: centre.x + ux * (reach + size), y: centre.y + uy * (reach + size))
        let side = CGPoint(x: -uy * size * 0.6, y: ux * size * 0.6)
        return [CGPoint(x: base.x + side.x, y: base.y + side.y), tip, CGPoint(x: base.x - side.x, y: base.y - side.y)]
    }

    /// All of them as one path, white with a thin dark edge.
    static func draw(_ holds: [EditedHold], on photo: CGRect, in context: CGContext) {
        let path = CGMutablePath()
        let place = CGAffineTransform(translationX: photo.minX, y: photo.minY)
        for corners in holds.compactMap({ points($0, in: photo.size) }) {
            path.addLines(between: corners, transform: place)
            path.closeSubpath()
        }
        guard !path.isEmpty else {
            return
        }
        context.setFillColor(UIColor.white.cgColor)
        context.addPath(path)
        context.fillPath()
        context.setStrokeColor(UIColor.black.withAlphaComponent(0.6).cgColor)
        context.setLineWidth(1)
        context.setLineJoin(.round)
        context.addPath(path)
        context.strokePath()
    }
}
