import SwiftUI

/// The wedge from the side: the hatched wall leaning over the climber, the wedge stuck to it, its edge lengths, the fold
/// at each corner and the tip's distance from the wall. Drawing only; the cut geometry does not depend on orientation.
struct CrossSectionView: View {
    let result: WedgeResult
    let wallAngle: Double

    var body: some View {
        Canvas { context, size in
            let scene = Scene(result: result, wallAngle: wallAngle)
            let transform = DiagramTransform(points: scene.drawn, margin: 0.2, size: size)
            let line = max(1, size.width * 0.006)
            drawWall(&context, transform, scene, line: line)
            context.fill(transform.path(scene.wedge), with: .color(.bwAccentSoft))
            context.stroke(transform.path(scene.wedge), with: .color(.bwTextHeading), lineWidth: line * 1.4)
            context.stroke(
                transform.path([scene.tip, scene.foot], closed: false), with: .color(.bwAccent),
                style: StrokeStyle(lineWidth: line, dash: [4, 3]))
            labelEdges(&context, transform, scene)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 360)
        .frame(maxWidth: .infinity)
        .accessibilityLabel("Cross section of the wedge")
    }

    private func drawWall(_ context: inout GraphicsContext, _ transform: DiagramTransform, _ scene: Scene, line: Double) {
        let band = transform.path([scene.wallLow, scene.wallHigh, scene.bandC, scene.bandD])
        context.drawLayer { layer in
            layer.clip(to: band)
            let low = transform.map(scene.wallLow)
            let high = transform.map(scene.wallHigh)
            let step = max(6, hypot(high.x - low.x, high.y - low.y) / 24)
            var hatch = Path()
            let box = band.boundingRect
            var x = box.minX - box.height
            while x < box.maxX {
                hatch.move(to: CGPoint(x: x, y: box.maxY))
                hatch.addLine(to: CGPoint(x: x + box.height, y: box.minY))
                x += step
            }
            layer.stroke(hatch, with: .color(.bwTextSecondary.opacity(0.6)), lineWidth: 1)
        }
        context.stroke(
            transform.path([scene.wallLow, scene.wallHigh], closed: false), with: .color(.bwTextHeading), lineWidth: line * 2.2)
    }

    /// Edge names go outside the wedge, the fold angles just inside each corner, the tip's distance beyond the tip. The
    /// offsets are in points and each label is anchored on the side facing away from the wedge, so labels keep their
    /// distance however small the wedge is drawn.
    private func labelEdges(_ context: inout GraphicsContext, _ transform: DiagramTransform, _ scene: Scene) {
        let wedge = scene.wedge.map(transform.map)
        let center = CGPoint(x: wedge.map(\.x).reduce(0, +) / 3, y: wedge.map(\.y).reduce(0, +) / 3)
        for index in wedge.indices {
            let a = wedge[index]
            let b = wedge[(index + 1) % wedge.count]
            let mid = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
            let name = result.crossSectionLabels[index]
            let length = GeometryMath.one(result.crossSectionEdgeLengths[index])
            label(&context, outside(mid, of: center, by: 14), "\(name) \(length) mm", .bwTextHeading, bold: true, from: center)
            let angle = GeometryMath.one(result.crossSectionEdgeAngles[index])
            label(&context, offset(a, from: center, by: -20), "\(angle)°", .bwAccent, bold: true, from: nil)
        }
        let tip = transform.map(scene.tip)
        let foot = transform.map(scene.foot)
        label(&context, outside(tip, of: foot, by: 12), "Tip \(GeometryMath.one(result.depth)) mm", .bwAccent, bold: true, from: foot)
    }

    private func offset(_ point: CGPoint, from center: CGPoint, by amount: Double) -> CGPoint {
        let dx = point.x - center.x
        let dy = point.y - center.y
        let size = max(hypot(dx, dy), 1e-6)
        return CGPoint(x: point.x + dx / size * amount, y: point.y + dy / size * amount)
    }

    private func outside(_ point: CGPoint, of center: CGPoint, by amount: Double) -> CGPoint {
        offset(point, from: center, by: amount)
    }

    /// With `from`, the text sits on the far side of its point (left edge to the right of it, right edge to the left).
    private func label(
        _ context: inout GraphicsContext, _ at: CGPoint, _ text: String, _ color: Color, bold: Bool, from: CGPoint?
    ) {
        var anchor = UnitPoint.center
        if let from {
            let dx = at.x - from.x
            anchor = dx > 12 ? .leading : dx < -12 ? .trailing : .center
        }
        context.draw(
            Text(text).font(.system(size: 11, weight: bold ? .bold : .regular)).foregroundColor(color), at: at, anchor: anchor)
    }
}
