import SwiftUI
import UIKit

/// The dark layer of the highlight "Changes": the photo goes dark except for the bright holds, which get their kind's line
/// and, where it fits, its sign. Drawn once for a viewport, like the other holds.
enum HoldHighlightDrawing {
    /// A hold smaller than this on screen gets no sign: it would hide the hold.
    private static let smallestWithSign: CGFloat = 15

    static func draw(_ marks: [HoldChangeMark], photo: CGRect, in context: CGContext, rect: CGRect) {
        let seen = marks.filter { $0.box.intersects(rect) }
        context.setFillColor(HoldChangeLook.dark.cgColor)
        context.fill(photo.intersection(rect))
        // Each hold is cut out by itself: where two overlap, one joined outline could go dark again.
        context.setBlendMode(.clear)
        for mark in seen {
            context.addPath(mark.path.cgPath)
            context.fillPath()
        }
        context.setBlendMode(.normal)
        // After the last cut, or a neighbour's would go through them.
        seen.forEach { line($0, in: context) }
        signed(seen).forEach { sign($0, in: context) }
    }

    /// The holds that get a sign, the largest first; one whose sign would touch another's gets none.
    static func signed(_ marks: [HoldChangeMark]) -> [HoldChangeMark] {
        marks.filter { $0.side >= smallestWithSign }
            .sorted { $0.side > $1.side }
            .reduce(into: []) { placed, mark in
                if !placed.contains(where: { $0.signBox.intersects(mark.signBox) }) {
                    placed.append(mark)
                }
            }
    }

    private static func line(_ mark: HoldChangeMark, in context: CGContext) {
        let look = HoldChangeLook(mark.kind)
        let width: CGFloat = mark.side < 14 ? 1.5 : 2.2
        context.setLineJoin(.round)
        context.setStrokeColor(HoldChangeLook.edge.cgColor)
        context.setLineWidth(width + 1.6)
        context.addPath(mark.path.cgPath)
        context.strokePath()
        context.setLineDash(phase: 0, lengths: look.dash)
        context.setStrokeColor(look.color.cgColor)
        context.setLineWidth(width)
        context.addPath(mark.path.cgPath)
        context.strokePath()
        context.setLineDash(phase: 0, lengths: [])
    }

    private static func sign(_ mark: HoldChangeMark, in context: CGContext) {
        let look = HoldChangeLook(mark.kind)
        let box = mark.signBox
        context.setFillColor(look.color.cgColor)
        context.fillEllipse(in: box)
        context.setStrokeColor(HoldChangeLook.edge.cgColor)
        context.setLineWidth(1.5)
        context.strokeEllipse(in: box)
        let scale: CGFloat = 11 / 24
        context.setLineWidth(4 * scale)
        context.setLineCap(.round)
        context.addPath(look.sign.applying(CGAffineTransform(translationX: box.minX + 3, y: box.minY + 3).scaledBy(x: scale, y: scale)).cgPath)
        context.strokePath()
        context.setLineCap(.butt)
    }
}
