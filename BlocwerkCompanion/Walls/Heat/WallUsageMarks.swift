import SwiftUI

/// The usage colours of a panel's holds on the wall view. A hold small on screen is drawn otherwise than in the editor:
/// a used one as a plain dot, a never used one not at all.
enum WallUsageMarks {
    /// A used hold narrower or lower than this on screen is a dot.
    static let dotBelow: CGFloat = 14
    /// A never used one below this gets no outline.
    static let unusedFrom: CGFloat = 12
    /// Less than in the editor: nothing else is written on a hold, and a phone's photo is small.
    static let numbersFrom: CGFloat = 16

    /// Each hold's look, number and outline on a photo of size 1 x 1, so a zoom only scales them. Holds the last update
    /// did not find are left out.
    static func unit(_ holds: [HoldsDocumentHold], counts: [UUID: Int]) -> [HoldHighlightMark] {
        holds.filter { !$0.kept }.map { hold in
            let count = counts[hold.id] ?? 0
            var look = UsageStep.of(count).look
            look.isFaint = count == 0
            return HoldHighlightMark(
                look: look, path: HoldOutline.path(for: hold, in: CGSize(width: 1, height: 1)),
                number: count > 0 ? count : nil)
        }
    }

    /// The marks in sight, in the points of `seen`, a part of the photo shown at `size`.
    static func parts(
        _ unit: [HoldHighlightMark], size: CGSize, seen: CGRect
    ) -> (marked: [HoldHighlightMark], dots: [HoldHighlightMark]) {
        let place = CGAffineTransform(translationX: -seen.minX, y: -seen.minY).scaledBy(x: size.width, y: size.height)
        let area = CGRect(origin: .zero, size: seen.size).insetBy(dx: -4, dy: -4)
        var marked: [HoldHighlightMark] = []
        var dots: [HoldHighlightMark] = []
        for mark in unit {
            let placed = HoldHighlightMark(look: mark.look, path: mark.path.applying(place), number: mark.number)
            guard placed.box.intersects(area) else {
                continue
            }
            if placed.side >= (mark.look.isFaint ? unusedFrom : dotBelow) {
                marked.append(placed)
            } else if !mark.look.isFaint {
                dots.append(placed)
            }
        }
        return (marked, dots)
    }

    /// Whether any never used hold of the panel has its outline at this size; the legend names them only then.
    static func drawsUnused(_ unit: [HoldHighlightMark], size: CGSize) -> Bool {
        unit.contains { mark in
            mark.look.isFaint && min(mark.box.width * size.width, mark.box.height * size.height) >= unusedFrom
        }
    }
}
