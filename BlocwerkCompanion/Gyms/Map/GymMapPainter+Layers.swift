import SwiftUI

/// The layers of a floor under its dots and words.
extension GymMapPainter {
    private var outline: Path? {
        picture.outline.map { path($0, closed: true) }
    }

    func floor(in context: GraphicsContext) {
        if let outline {
            context.fill(outline, with: .color(.bwMapFloor))
        }
    }

    /// Mats and climbing walls.
    func zones(_ zones: [GymMapZone], fill: Color, edge: Color, in context: GraphicsContext) {
        for zone in zones {
            let shape = path(zone.points.map(\.cg), closed: true)
            context.fill(shape, with: .color(fill))
            stroke(shape, edge, 1.2, in: context)
        }
    }

    func sections(in context: GraphicsContext) {
        for patch in picture.patches {
            let shape = path(patch.points, closed: true)
            var fill = context
            fill.opacity = patch.isPale ? 0.4 : 1
            fill.fill(shape, with: .color(patch.isPale ? .bwMapOlder : GymMapAgeSquare.color(patch.age)))
            stroke(shape, .bwMapLine, 1.4, in: context)
        }
    }

    func stairs(in context: GraphicsContext) {
        for stairs in picture.stairs {
            let corners = GymMapFeatures.corners(of: stairs)
            var lines = path(corners, closed: true)
            context.fill(lines, with: .color(.bwMapStairs))
            let steps = GymMapFeatures.steps(height: stairs.height, scale: viewport.scale)
            for step in 1..<steps {
                let t = CGFloat(step) / CGFloat(steps)
                let between = { (a: CGPoint, b: CGPoint) in
                    viewport.screen(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
                }
                lines.move(to: between(corners[0], corners[3]))
                lines.addLine(to: between(corners[1], corners[2]))
            }
            stroke(lines, .bwMapLine, 1.2, in: context)
        }
    }

    func outline(in context: GraphicsContext) {
        if let outline {
            stroke(outline, .bwTextHeading, 2.6, in: context)
        }
    }

    func walls(in context: GraphicsContext) {
        for wall in picture.walls {
            let width = GymMapFeatures.width(of: wall.thickness, scale: viewport.scale)
            stroke(path(wall.points.map(\.cg), closed: false), .bwTextHeading, width, in: context)
        }
    }

    func openLine(in context: GraphicsContext) {
        if let open = picture.patches.first(where: { $0.id == picture.open }) {
            stroke(path(open.points, closed: true), .bwAccent, 3.4, in: context)
        }
    }
}
