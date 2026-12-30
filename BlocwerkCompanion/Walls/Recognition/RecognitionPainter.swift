import SwiftUI

/// Draws what moves, onto the photo at its size of this moment, from a layout made at a zoom step.
struct RecognitionPainter {
    let layout: RecognitionLayout
    let size: CGSize

    private var measures: RecognitionArrow.Measures { layout.measures }
    private var scale: Double { layout.measures.scale }

    func box(_ share: CGRect) -> CGRect {
        CGRect(
            x: share.minX * size.width, y: share.minY * size.height, width: share.width * size.width,
            height: share.height * size.height)
    }

    /// The boxes that wait for their outline.
    func boxes(_ context: GraphicsContext, _ boxes: [CGRect]) {
        // One path of 1,200 boxes takes far longer to fill in than twenty of 60.
        for start in stride(from: 0, to: boxes.count, by: 60) {
            var (frames, corners) = (Path(), Path())
            for share in boxes[start..<min(start + 60, boxes.count)] {
                let box = box(share)
                frames.addRect(box)
                RecognitionInk.addCorners(box, length: 9, to: &corners)
            }
            RecognitionInk.cased(context, frames, width: 0.8, color: .white.opacity(0.62), edge: 0.34, scale: scale)
            RecognitionInk.cased(context, corners, width: 2.1, color: .white, edge: 0.7, scale: scale)
        }
    }

    /// One hold on its way towards a level.
    func moving(_ context: GraphicsContext, _ hold: RecognitionHold, towards level: RecognitionLevel, share: Double) {
        switch level {
        case .hidden: break
        case .box: landing(context, hold, share: share)
        case .outline: melt(context, hold, share: share)
        case .pull: pull(context, hold, arrow: layout.arrows[hold.id], share: Self.easeOut(share))
        }
    }

    func pull(_ context: GraphicsContext, _ hold: RecognitionHold, arrow: RecognitionArrow?, share: Double) {
        guard let arrow else {
            return
        }
        let factor = layout.size.width > 0 ? size.width / layout.size.width : 1
        let scaled = { (point: CGPoint) in CGPoint(x: point.x * factor, y: point.y * factor) }
        if arrow.isQuestion {
            RecognitionInk.question(context, at: scaled(arrow.tip), scale: scale, share: share)
            return
        }
        let (start, tip) = (scaled(arrow.start), scaled(arrow.tip))
        let grown = RecognitionArrow(
            start: start, tip: CGPoint(x: start.x + (tip.x - start.x) * share, y: start.y + (tip.y - start.y) * share))
        var arrows: RecognitionPicture.Arrows = (Path(), Path())
        RecognitionInk.add(grown, to: &arrows, measures: measures)
        let isUnsure = if case .unsure? = hold.pull { true } else { false }
        RecognitionInk.pull(context, arrows, isUnsure: isUnsure, scale: scale)
    }

    /// A box lands: from larger to its size, red to white, with a flash.
    private func landing(_ context: GraphicsContext, _ hold: RecognitionHold, share: Double) {
        let grow = 1.95 - 0.95 * Self.easeOut(min(share / 0.62, 1))
        let box = box(hold.box)
        let grown = box.insetBy(dx: box.width * (1 - grow) / 2, dy: box.height * (1 - grow) / 2)
        var faded = context
        faded.opacity = min(share * 6, 1)
        if share > 0.42 {
            faded.fill(Path(grown), with: .color(.white.opacity(0.42 * (1 - (share - 0.42) / 0.58))))
        }
        let color = RecognitionInk.white.towards(RecognitionInk.lead, min((1 - share) / 0.4, 1))
        RecognitionInk.cased(faded, RecognitionInk.corners(grown, length: 9), width: 2.4, color: color, edge: 0.7, scale: scale)
    }

    /// The box gives way to the outline point by point, round the hold, with a red tip leading.
    private func melt(_ context: GraphicsContext, _ hold: RecognitionHold, share: Double) {
        let ring = ring(hold, share: share)
        let color = RecognitionInk.line(hold.color)
        var path = Path()
        path.addRing(ring)
        context.fill(path, with: .color(color.color.opacity(0.34 * sin(.pi * share))))
        RecognitionInk.cased(
            context, path, width: 1.7 + 0.4 * share, color: RecognitionInk.white.towards(color, share), scale: scale)
        guard share <= 0.85, !ring.isEmpty else {
            return
        }
        let lead = ring[min(Int(share / 0.85 * Double(ring.count)), ring.count - 1)]
        let radius = 2.7 * scale
        let dot = Path(ellipseIn: CGRect(x: lead.x - radius, y: lead.y - radius, width: radius * 2, height: radius * 2))
        context.fill(dot, with: .color(RecognitionInk.lead.color))
        context.stroke(dot, with: .color(.white), lineWidth: 1)
    }

    /// Each point of the outline comes from where its ray from the centre meets the box.
    private func ring(_ hold: RecognitionHold, share: Double) -> [CGPoint] {
        let outline = hold.shape(in: size)
        let box = box(hold.box)
        return outline.enumerated().map { place, point in
            let way = Self.easeInOut(min(max(share * 1.65 - Double(place) / Double(outline.count) * 0.65, 0), 1))
            let (dx, dy) = (point.x - box.midX, point.y - box.midY)
            let out = min(box.width / 2 / max(abs(dx), 0.01), box.height / 2 / max(abs(dy), 0.01))
            let from = CGPoint(x: box.midX + dx * out, y: box.midY + dy * out)
            return CGPoint(x: from.x + (point.x - from.x) * way, y: from.y + (point.y - from.y) * way)
        }
    }

    static func easeOut(_ share: Double) -> Double {
        1 - pow(1 - share, 4)
    }

    static func easeInOut(_ share: Double) -> Double {
        share < 0.5 ? 4 * pow(share, 3) : 1 - pow(2 - 2 * share, 3) / 2
    }
}
