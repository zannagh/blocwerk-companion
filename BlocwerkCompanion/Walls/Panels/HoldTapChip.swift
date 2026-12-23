import CoreGraphics

/// Where the chip of a tapped hold stands: over the hold and centred on it, or the free place nearest to that, inside the
/// part of the photo that shows, clear of the hold and of the buttons. Where no place is free the hold stays clear and
/// the buttons cover as little as can be. A hold that was panned out of view takes its chip along.
enum HoldTapChip {
    private static let gap: CGFloat = 10
    private static let margin: CGFloat = 4

    /// Leaves room for a chevron on either side, so the longest words fit between them.
    static func maxWidth(in visible: CGRect) -> CGFloat {
        max(visible.width - 2 * (HoldTapButtons.padding + HoldTapButtons.chevron + margin), 80)
    }

    /// `chip` is the label's measured size.
    static func centre(of chip: CGSize, hold: CGRect, visible: CGRect, buttons: [CGRect] = []) -> CGPoint {
        let half = CGSize(width: chip.width / 2, height: chip.height / 2)
        let wanted = CGPoint(x: hold.midX, y: hold.minY - gap - half.height)
        guard hold.intersects(visible) else {
            return wanted
        }
        let area = visible.insetBy(dx: margin + half.width, dy: margin + half.height)
        guard !area.isNull else {
            return CGPoint(x: visible.midX, y: visible.midY)
        }
        func inside(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: min(max(x, area.minX), area.maxX), y: min(max(y, area.minY), area.maxY))
        }
        func isClear(_ place: CGPoint, of frame: CGRect) -> Bool {
            abs(place.x - frame.midX) >= half.width + frame.width / 2 + margin - 0.01
                || abs(place.y - frame.midY) >= half.height + frame.height / 2 + margin - 0.01
        }
        func distance(_ place: CGPoint) -> CGFloat {
            hypot(place.x - wanted.x, place.y - wanted.y)
        }

        // Over or under the hold, or right beside a button.
        let xs = [wanted.x] + buttons.flatMap { [$0.minX - margin - half.width, $0.maxX + margin + half.width] }
        let ys = [wanted.y, hold.maxY + gap + half.height, area.maxY]
            + buttons.flatMap { [$0.minY - margin - half.height, $0.maxY + margin + half.height] }
        let places = ys.flatMap { y in xs.map { x in inside(x, y) } }.filter { isClear($0, of: hold) }
        let free = places.filter { place in buttons.allSatisfy { isClear(place, of: $0) } }
        if let nearest = free.min(by: { distance($0) < distance($1) }) {
            return nearest
        }
        func covered(_ place: CGPoint) -> CGFloat {
            let frame = CGRect(x: place.x - half.width, y: place.y - half.height, width: chip.width, height: chip.height)
            return buttons.map { $0.intersection(frame) }.filter { !$0.isNull }.reduce(0) { $0 + $1.width * $1.height }
        }
        if let least = places.min(by: { (covered($0), distance($0)) < (covered($1), distance($1)) }) {
            return least
        }
        let hasMoreRoomAbove = hold.minY - visible.minY >= visible.maxY - hold.maxY
        return inside(hold.midX, hasMoreRoomAbove ? area.minY : area.maxY)
    }
}
