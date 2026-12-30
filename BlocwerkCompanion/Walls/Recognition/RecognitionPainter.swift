import SwiftUI

/// Draws holds from a layout made at a zoom step, onto the photo at its size of this moment. Positions are scaled; line
/// widths stay in screen points.
struct RecognitionPainter {
    let layout: RecognitionLayout
    let size: CGSize

    private var factor: CGFloat {
        layout.size.width > 0 ? size.width / layout.size.width : 1
    }

    private var scale: Double { layout.measures.scale }

    func points(_ shares: [CGPoint]) -> [CGPoint] {
        shares.map { RecognitionLayout.point($0, size) }
    }

    func box(_ share: CGRect) -> CGRect {
        CGRect(
            x: share.minX * size.width, y: share.minY * size.height, width: share.width * size.width,
            height: share.height * size.height)
    }

    /// Finished outlines and arrows, one path for each look, so that 1,200 holds stay a handful of strokes.
    func settled(_ context: GraphicsContext, _ holds: [RecognitionHold], levels: [UUID: RecognitionLevel]) {
        var outlines: [String: Path] = [:]
        var sure = (shaft: Path(), head: Path())
        var unsure = (shaft: Path(), head: Path())
        var unknown: [CGPoint] = []
        for hold in holds where levels[hold.id] ?? .hidden >= .outline {
            outlines[hold.color ?? "", default: Path()].addPath(RecognitionInk.closed(points(hold.shape)))
            guard levels[hold.id] == .pull, let arrow = layout.arrows[hold.id].map(scaled) else {
                continue
            }
            let paths = RecognitionInk.arrow(arrow, share: 1, scale: scale)
            switch hold.pull {
            case .unknown?:
                unknown.append(arrow.tip)
            case .unsure?:
                unsure.shaft.addPath(paths.shaft)
                unsure.head.addPath(paths.head)
            default:
                sure.shaft.addPath(paths.shaft)
                sure.head.addPath(paths.head)
            }
        }
        for (color, path) in outlines {
            RecognitionInk.cased(context, path, width: 2.1 * scale, color: HoldPalette.stroke(color.isEmpty ? nil : color))
        }
        RecognitionInk.pull(context, sure, isUnsure: false, scale: scale)
        RecognitionInk.pull(context, unsure, isUnsure: true, scale: scale)
        for point in unknown {
            RecognitionInk.question(context, at: point, scale: scale)
        }
    }

    /// One hold on its way towards a level.
    func moving(_ context: GraphicsContext, _ hold: RecognitionHold, towards level: RecognitionLevel, share: Double) {
        switch level {
        case .hidden:
            break
        case .box:
            let grow = 1.95 - 0.95 * eased(min(share / 0.62, 1))
            let box = box(hold.box)
            let grown = box.insetBy(dx: box.width * (1 - grow) / 2, dy: box.height * (1 - grow) / 2)
            var faded = context
            faded.opacity = min(share * 6, 1)
            RecognitionInk.cased(faded, RecognitionInk.corners(grown, length: 9), width: 2.4, color: .white)
        case .outline:
            melt(context, hold, share: share)
        case .pull:
            pull(context, hold, arrow: layout.arrows[hold.id], share: eased(share))
        }
    }

    func pull(_ context: GraphicsContext, _ hold: RecognitionHold, arrow: RecognitionArrow?, share: Double) {
        guard let arrow = arrow.map(scaled) else {
            return
        }
        if hold.pull == .unknown {
            RecognitionInk.question(context, at: arrow.tip, scale: scale * share)
            return
        }
        let isUnsure = if case .unsure? = hold.pull { true } else { false }
        RecognitionInk.pull(
            context, RecognitionInk.arrow(arrow, share: share, scale: scale), isUnsure: isUnsure, scale: scale)
    }

    /// The box gives way to the outline point by point, round the hold.
    private func melt(_ context: GraphicsContext, _ hold: RecognitionHold, share: Double) {
        let outline = points(hold.shape)
        let box = box(hold.box)
        let ring = outline.enumerated().map { place, point in
            let way = eased(min(max(share * 1.65 - Double(place) / Double(outline.count) * 0.65, 0), 1))
            let (dx, dy) = (point.x - box.midX, point.y - box.midY)
            let out = min(box.width / 2 / max(abs(dx), 0.01), box.height / 2 / max(abs(dy), 0.01))
            let from = CGPoint(x: box.midX + dx * out, y: box.midY + dy * out)
            return CGPoint(x: from.x + (point.x - from.x) * way, y: from.y + (point.y - from.y) * way)
        }
        let path = RecognitionInk.closed(ring)
        let color = HoldPalette.stroke(hold.color)
        context.fill(path, with: .color(color.opacity(0.34 * sin(.pi * share))))
        RecognitionInk.cased(context, path, width: 2 * scale, color: share < 0.5 ? .white : color)
    }

    private func scaled(_ arrow: RecognitionArrow) -> RecognitionArrow {
        RecognitionArrow(
            start: CGPoint(x: arrow.start.x * factor, y: arrow.start.y * factor),
            tip: CGPoint(x: arrow.tip.x * factor, y: arrow.tip.y * factor))
    }

    private func eased(_ share: Double) -> Double {
        1 - pow(1 - share, 3)
    }
}
