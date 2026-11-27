import SwiftUI

/// The whole wall flattened onto the box face, so missed corners show without walking back.
struct CoverageStrip: View {
    let coverage: CoverageDisplay

    var body: some View {
        Canvas { context, size in
            let wall = coverage.wallSize
            guard wall.x > 0, wall.y > 0 else {
                return
            }
            let scale = min(size.width / CGFloat(wall.x), size.height / CGFloat(wall.y))
            let origin = CGPoint(
                x: (size.width - CGFloat(wall.x) * scale) / 2,
                y: (size.height + CGFloat(wall.y) * scale) / 2)
            let frame = CGRect(
                x: origin.x, y: origin.y - CGFloat(wall.y) * scale,
                width: CGFloat(wall.x) * scale, height: CGFloat(wall.y) * scale)
            context.fill(Path(frame), with: .color(.black.opacity(0.35)))
            let side = CGFloat(CoverageRules.patchSize) * scale
            for item in coverage.patches {
                let position = item.patch.wallPosition
                let rect = CGRect(
                    x: origin.x + CGFloat(position.x) * scale - side / 2,
                    y: origin.y - CGFloat(position.y) * scale - side / 2,
                    width: side, height: side)
                context.fill(Path(rect), with: .color(item.status.color))
            }
            context.stroke(Path(frame), with: .color(.white.opacity(0.6)), lineWidth: 1)
        }
        .accessibilityLabel("Coverage of the whole wall")
    }
}
