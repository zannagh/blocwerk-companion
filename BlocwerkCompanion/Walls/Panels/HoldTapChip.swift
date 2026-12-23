import CoreGraphics

/// Where the chip of a tapped hold stands: over the hold, under it when there is no room above, on the roomier side when
/// there is too little on both. It is centred on the hold as far as the part of the photo that shows and the buttons over
/// it allow. A hold that was panned out of view takes its chip along.
enum HoldTapChip {
    private static let gap: CGFloat = 10
    private static let margin: CGFloat = 4
    /// The padding and size of a chevron and of a round tool, as `PanelControls` and `PanelHeatControls` draw them.
    private static let padding = BWSpace.m
    private static let chevron: CGFloat = 44
    private static let tool: CGFloat = 38
    private static let legend = CGSize(width: 162, height: 32)

    /// Leaves room for a button on either side, so the longest words fit between them.
    static func maxWidth(in visible: CGRect) -> CGFloat {
        max(visible.width - 2 * (padding + chevron + margin), 80)
    }

    /// The buttons at the sides of the part that shows: a chevron to each neighbour, "Show all holds" and the heat.
    static func buttons(in visible: CGRect, hasLeft: Bool, hasRight: Bool, showsHeat: Bool) -> [CGRect] {
        let low = visible.maxY - padding
        var frames = [CGRect(x: visible.maxX - padding - tool, y: low - tool, width: tool, height: tool)]
        if hasLeft {
            frames.append(CGRect(x: visible.minX + padding, y: visible.midY - chevron / 2, width: chevron, height: chevron))
        }
        if hasRight {
            frames.append(CGRect(
                x: visible.maxX - padding - chevron, y: visible.midY - chevron / 2, width: chevron, height: chevron))
        }
        let left = visible.minX + padding
        if showsHeat {
            frames.append(CGRect(origin: CGPoint(x: left, y: low - legend.height), size: legend))
            frames.append(CGRect(
                x: left, y: low - legend.height - BWSpace.s - tool, width: 2 * tool + BWSpace.s, height: tool))
        } else {
            frames.append(CGRect(x: left, y: low - tool, width: tool, height: tool))
        }
        return frames
    }

    /// `chip` is the label's measured size.
    static func centre(of chip: CGSize, hold: CGRect, visible: CGRect, buttons: [CGRect] = []) -> CGPoint {
        let above = hold.minY - gap - chip.height / 2
        guard hold.intersects(visible) else {
            return CGPoint(x: hold.midX, y: above)
        }
        let top = visible.minY + margin + chip.height / 2
        let bottom = visible.maxY - margin - chip.height / 2
        let below = hold.maxY + gap + chip.height / 2
        let hasMoreRoomAbove = hold.minY - visible.minY >= visible.maxY - hold.maxY
        let y = above >= top ? above : below <= bottom ? below : hasMoreRoomAbove ? top : bottom

        // Only a button at the chip's own height is in its way.
        var left = visible.minX + margin, right = visible.maxX - margin
        for button in buttons where abs(button.midY - y) < (button.height + chip.height) / 2 + margin {
            if button.midX < visible.midX {
                left = max(left, button.maxX + margin)
            } else {
                right = min(right, button.minX - margin)
            }
        }
        return CGPoint(x: min(max(hold.midX, left + chip.width / 2), right - chip.width / 2), y: y)
    }
}
