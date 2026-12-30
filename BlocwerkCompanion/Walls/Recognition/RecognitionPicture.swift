import SwiftUI

/// Finished outlines and arrows as a few paths, one for each look, so that 1,200 holds stay a handful of strokes. In the
/// points of the layout it is made from.
struct RecognitionPicture: Sendable {
    typealias Arrows = (shaft: Path, head: Path)

    let size: CGSize
    let measures: RecognitionArrow.Measures
    private(set) var boxes = Path()
    private(set) var outlines: [String?: Path] = [:]
    private(set) var sure: Arrows = (Path(), Path())
    private(set) var unsure: Arrows = (Path(), Path())
    private(set) var questions: [CGPoint] = []

    init(_ layout: RecognitionLayout, holds: [RecognitionHold] = [], levels: [Int: RecognitionLevel] = [:]) {
        (size, measures) = (layout.size, layout.measures)
        for hold in holds {
            add(hold, level: levels[hold.id] ?? .hidden, from: layout)
        }
    }

    private mutating func add(_ hold: RecognitionHold, level: RecognitionLevel, from layout: RecognitionLayout) {
        guard level >= .outline, let outline = layout.outlines[hold.id] else {
            return
        }
        outlines[hold.color, default: Path()].addRing(outline.points)
        for ring in hold.holes {
            outlines[hold.color]?.addRing(ring.map { RecognitionGeometry.point($0, in: size) })
        }
        guard level == .pull, let arrow = layout.arrows[hold.id] else {
            return
        }
        switch hold.pull {
        case .unknown?: questions.append(arrow.tip)
        case .unsure?: RecognitionInk.add(arrow, to: &unsure, measures: measures)
        default: RecognitionInk.add(arrow, to: &sure, measures: measures)
        }
    }

    /// On the photo at its size of this moment: positions are scaled, line widths stay in screen points.
    func draw(_ context: GraphicsContext, at now: CGSize) {
        let factor = size.width > 0 ? now.width / size.width : 1
        let scaling = CGAffineTransform(scaleX: factor, y: factor)
        let scaled = { (arrows: Arrows) in (arrows.shaft.applying(scaling), arrows.head.applying(scaling)) }
        for (color, path) in outlines {
            RecognitionInk.cased(
                context, path.applying(scaling), width: 2.1, color: RecognitionInk.line(color).color, scale: measures.scale)
        }
        RecognitionInk.pull(context, scaled(sure), isUnsure: false, scale: measures.scale)
        RecognitionInk.pull(context, scaled(unsure), isUnsure: true, scale: measures.scale)
        for point in questions {
            RecognitionInk.question(context, at: point.applying(scaling), scale: measures.scale)
        }
    }
}

extension Path {
    /// Without the points that nobody could tell apart: on a small hold they are most of them, and each costs.
    mutating func addRing(_ points: [CGPoint]) {
        guard var last = points.first else {
            return
        }
        move(to: last)
        for point in points where abs(point.x - last.x) + abs(point.y - last.y) >= 1 {
            addLine(to: point)
            last = point
        }
        closeSubpath()
    }
}
