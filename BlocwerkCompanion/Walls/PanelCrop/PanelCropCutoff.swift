import Foundation

/// Which holds a crop removes, decided as the instance does (its `PanelCropCutoff`): only a hold that lies outside with
/// its whole shape. Any part inside, even with the centre outside, keeps it. A hold without an outline counts as its
/// circle.
enum PanelCropCutoff {
    static func isCutOff(_ hold: EditedHold, by rect: PanelCropRect) -> Bool {
        var shape = outline(hold, in: rect)
        shape = clip(shape, distance: { $0.x })
        shape = clip(shape, distance: { 1 - $0.x })
        shape = clip(shape, distance: { $0.y })
        shape = clip(shape, distance: { 1 - $0.y })
        return shape.isEmpty
    }

    /// The hold's corners as the cropped photo has them, where the crop is the unit square.
    private static func outline(_ hold: EditedHold, in rect: PanelCropRect) -> [CGPoint] {
        let centre = CGPoint(x: (hold.x - rect.left) / rect.width, y: (hold.y - rect.top) / rect.height)
        if let shape = hold.shapePoints, shape.count >= 3 {
            return shape.map { CGPoint(x: centre.x + $0.dx / rect.width, y: centre.y + $0.dy / rect.height) }
        }
        let radius = hold.radius / (rect.width * rect.height).squareRoot()
        return (0..<16).map {
            let angle = Double($0) * 2 * .pi / 16
            return CGPoint(x: centre.x + cos(angle) * radius, y: centre.y + sin(angle) * radius)
        }
    }

    /// What is left of the shape on the side of one edge where `distance` is not negative.
    private static func clip(_ shape: [CGPoint], distance: (CGPoint) -> Double) -> [CGPoint] {
        var left: [CGPoint] = []
        for (index, point) in shape.enumerated() {
            let before = shape[(index + shape.count - 1) % shape.count]
            let here = distance(point), there = distance(before)
            if (here >= 0) != (there >= 0) {
                let share = there / (there - here)
                left.append(CGPoint(x: before.x + (point.x - before.x) * share, y: before.y + (point.y - before.y) * share))
            }
            if here >= 0 {
                left.append(point)
            }
        }
        return left
    }
}
