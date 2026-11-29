import SwiftUI

/// The assembled volume in isometric view: its base, faces and edges to the apex (or the roof's ridge).
struct IsometricView: View {
    let result: VolumeResult

    var body: some View {
        Canvas { context, size in
            let base = result.baseVertices.map(VolumeCalculator.project)
            var all = base + [VolumeCalculator.project(result.apex)]
            if let bottom = result.bottomApex {
                all.append(VolumeCalculator.project(bottom))
            }
            let ridge = result.ridgeVertices?.map(VolumeCalculator.project)
            all += ridge ?? []
            let transform = DiagramTransform(points: all, margin: 0.1, size: size)
            let line = max(1, size.width * 0.006)
            for (index, point) in base.enumerated() {
                stroke(&context, transform, point, base[(index + 1) % base.count], .bwTextSecondary, line)
            }
            if let ridge, ridge.count == 2 {
                drawRoof(&context, transform, base: base, ridge: ridge, line: line)
            } else {
                drawPyramid(&context, transform, base: base, line: line)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 340)
        .frame(maxWidth: .infinity)
        .accessibilityLabel("Assembled view")
    }

    private func drawRoof(
        _ context: inout GraphicsContext, _ transform: DiagramTransform, base: [CutPoint2], ridge: [CutPoint2], line: Double
    ) {
        for (index, a) in base.enumerated() {
            let b = base[(index + 1) % base.count]
            let ra = Self.nearest(a, ridge)
            let rb = Self.nearest(b, ridge)
            fill(&context, transform, ra == rb ? [a, b, ra] : [a, b, rb, ra], index, line)
        }
        stroke(&context, transform, ridge[0], ridge[1], .bwTextHeading, line)
        for point in base {
            stroke(&context, transform, point, Self.nearest(point, ridge), .bwTextHeading, line)
        }
    }

    private func drawPyramid(_ context: inout GraphicsContext, _ transform: DiagramTransform, base: [CutPoint2], line: Double) {
        let apex = VolumeCalculator.project(result.apex)
        for (index, a) in base.enumerated() {
            fill(&context, transform, [a, base[(index + 1) % base.count], apex], index, line)
        }
        for point in base {
            stroke(&context, transform, point, apex, .bwTextHeading, line)
        }
        guard let bottom = result.bottomApex.map(VolumeCalculator.project) else {
            return
        }
        for (index, a) in base.enumerated() {
            let path = transform.path([a, base[(index + 1) % base.count], bottom])
            context.fill(path, with: .color(index % 2 == 0 ? .bwAccentSoft : Color.bwSecondaryTint.opacity(0.1)))
            context.stroke(path, with: .color(.bwTextHeading), style: StrokeStyle(lineWidth: line, dash: [5, 3]))
        }
    }

    private func fill(
        _ context: inout GraphicsContext, _ transform: DiagramTransform, _ outline: [CutPoint2], _ index: Int, _ line: Double
    ) {
        let path = transform.path(outline)
        context.fill(path, with: .color(index % 2 == 0 ? .bwAccentSoft : Color.bwSecondaryTint.opacity(0.15)))
        context.stroke(path, with: .color(.bwTextHeading), lineWidth: line)
    }

    private func stroke(
        _ context: inout GraphicsContext, _ transform: DiagramTransform, _ a: CutPoint2, _ b: CutPoint2, _ color: Color, _ width: Double
    ) {
        context.stroke(transform.path([a, b], closed: false), with: .color(color), lineWidth: width)
    }

    private static func nearest(_ point: CutPoint2, _ candidates: [CutPoint2]) -> CutPoint2 {
        func squared(_ p: CutPoint2) -> Double {
            (p.x - point.x) * (p.x - point.x) + (p.y - point.y) * (p.y - point.y)
        }
        return candidates.min { squared($0) < squared($1) } ?? point
    }
}
