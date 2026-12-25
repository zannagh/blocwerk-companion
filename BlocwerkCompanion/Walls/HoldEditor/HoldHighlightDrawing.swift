import SwiftUI
import UIKit

/// The dark layer of a highlight: the photo goes dark except for the bright holds, which get their look's paint and line
/// and, where it fits, its sign or their number. A faint hold gets a thin line only. Drawn once for a viewport, like the other holds.
enum HoldHighlightDrawing {
    /// A hold smaller than this on screen gets no sign: it would hide the hold.
    private static let smallestWithSign: CGFloat = 15
    /// A number needs a hold this large, and this much room around its middle.
    static let smallestWithNumber: CGFloat = 24
    private static let numberRoom: CGFloat = 18
    private static let numberFont = UIFont.systemFont(ofSize: 14, weight: .bold)

    static func draw(
        _ marks: [HoldHighlightMark], photo: CGRect, in context: CGContext, rect: CGRect, numbersFrom: CGFloat = smallestWithNumber
    ) {
        let seen = marks.filter { $0.box.intersects(rect) }
        context.setFillColor(HighlightLook.dark.cgColor)
        context.fill(photo.intersection(rect))
        // Each hold is cut out by itself: where two overlap, one joined outline could go dark again.
        context.setBlendMode(.clear)
        let bright = seen.filter { !$0.look.isFaint }
        for mark in bright {
            context.addPath(mark.path.cgPath)
            context.fillPath(using: .evenOdd)
        }
        context.setBlendMode(.normal)
        // After the last cut, or a neighbour's would go through them.
        seen.filter(\.look.isFaint).forEach { faint($0, in: context) }
        for mark in bright {
            paint(mark, in: context)
            line(mark, in: context)
        }
        signed(bright).forEach { sign($0, in: context) }
        numbered(bright, from: numbersFrom).forEach(number)
    }

    /// Holds too small for paint and outline: the full colour with one thin dark edge.
    static func dots(_ marks: [HoldHighlightMark], in context: CGContext) {
        context.setStrokeColor(HighlightLook.edge.cgColor)
        context.setLineWidth(1)
        for mark in marks {
            context.setFillColor(mark.look.color.cgColor)
            context.addPath(mark.path.cgPath)
            context.fillPath(using: .evenOdd)
            context.addPath(mark.path.cgPath)
            context.strokePath()
        }
    }

    /// The holds that get a sign, the largest first; one whose sign would touch another's gets none.
    static func signed(_ marks: [HoldHighlightMark]) -> [HoldHighlightMark] {
        apart(marks.filter { $0.look.sign != nil }, side: \.side, box: \.signBox)
    }

    /// Of small marks on holds (a sign, a badge) those that are drawn: none on a hold too small for it, and where two
    /// would touch, the larger hold's.
    static func apart<Mark>(_ marks: [Mark], side: (Mark) -> CGFloat, box: (Mark) -> CGRect) -> [Mark] {
        // Each box is asked for once: with hundreds of marks, asking again for every pair takes too long.
        var taken: [CGRect] = []
        return marks.filter { side($0) >= smallestWithSign }
            .sorted { side($0) > side($1) }
            .filter { mark in
                let frame = box(mark)
                guard !taken.contains(where: { $0.intersects(frame) }) else {
                    return false
                }
                taken.append(frame)
                return true
            }
    }

    /// The holds whose number is written, the largest first; one whose number would touch another's is left out.
    static func numbered(_ marks: [HoldHighlightMark], from smallest: CGFloat = smallestWithNumber) -> [HoldHighlightMark] {
        marks.filter { $0.number != nil && $0.side >= smallest }
            .sorted { $0.side > $1.side }
            .reduce(into: []) { placed, mark in
                let touches = placed.contains {
                    abs($0.box.midX - mark.box.midX) < numberRoom && abs($0.box.midY - mark.box.midY) < numberRoom
                }
                if !touches {
                    placed.append(mark)
                }
            }
    }

    private static func paint(_ mark: HoldHighlightMark, in context: CGContext) {
        guard mark.look.painted else {
            return
        }
        context.setFillColor(mark.look.color.withAlphaComponent(0.72).cgColor)
        context.addPath(mark.path.cgPath)
        context.fillPath(using: .evenOdd)
    }

    private static func faint(_ mark: HoldHighlightMark, in context: CGContext) {
        context.setLineDash(phase: 0, lengths: mark.look.dash)
        context.setStrokeColor(mark.look.color.withAlphaComponent(0.42).cgColor)
        context.setLineWidth(1)
        context.addPath(mark.path.cgPath)
        context.strokePath()
        context.setLineDash(phase: 0, lengths: [])
    }

    /// White with a dark edge, in the middle of the hold; into the current graphics context.
    private static func number(_ mark: HoldHighlightMark) {
        guard let number = mark.number else {
            return
        }
        let text = String(number) as NSString
        let size = text.size(withAttributes: [.font: numberFont])
        let at = CGPoint(x: mark.box.midX - size.width / 2, y: mark.box.midY - size.height / 2)
        UIGraphicsGetCurrentContext()?.setLineJoin(.round)
        // The edge first: drawn with the digits it would eat into them.
        text.draw(at: at, withAttributes: [.font: numberFont, .strokeColor: HighlightLook.edge, .strokeWidth: 25])
        text.draw(at: at, withAttributes: [.font: numberFont, .foregroundColor: UIColor.white])
    }

    private static func line(_ mark: HoldHighlightMark, in context: CGContext) {
        let look = mark.look
        let width: CGFloat = mark.side < 14 ? 1.5 : 2.2
        context.setLineJoin(.round)
        context.setStrokeColor(HighlightLook.edge.cgColor)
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

    private static func sign(_ mark: HoldHighlightMark, in context: CGContext) {
        let look = mark.look
        let box = mark.signBox
        guard let path = look.sign?.path else {
            return
        }
        context.setFillColor(look.color.cgColor)
        context.fillEllipse(in: box)
        context.setStrokeColor(HighlightLook.edge.cgColor)
        context.setLineWidth(1.5)
        context.strokeEllipse(in: box)
        let scale: CGFloat = 11 / 24
        context.setLineWidth(4 * scale)
        context.setLineCap(.round)
        context.addPath(path.applying(CGAffineTransform(translationX: box.minX + 3, y: box.minY + 3).scaledBy(x: scale, y: scale)).cgPath)
        context.strokePath()
        context.setLineCap(.butt)
    }
}
