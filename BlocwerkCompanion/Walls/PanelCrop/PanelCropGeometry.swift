import Foundation

/// Moving and resizing the crop box inside the photo, keeping at least a tenth of each side.
enum PanelCropGeometry {
    static func moved(_ rect: PanelCropRect, dx: Double, dy: Double) -> PanelCropRect {
        var moved = rect
        moved.left = min(max(rect.left + dx, 0), 1 - rect.width)
        moved.top = min(max(rect.top + dy, 0), 1 - rect.height)
        return moved
    }

    /// Drags one corner; the opposite one stays.
    static func resized(_ rect: PanelCropRect, corner: PanelCropCorner, dx: Double, dy: Double) -> PanelCropRect {
        var left = rect.left
        var top = rect.top
        var right = rect.left + rect.width
        var bottom = rect.top + rect.height
        let min = PanelCropRect.minSide
        if corner.movesLeft {
            left = Swift.min(Swift.max(left + dx, 0), right - min)
        } else {
            right = Swift.max(Swift.min(right + dx, 1), left + min)
        }
        if corner.movesTop {
            top = Swift.min(Swift.max(top + dy, 0), bottom - min)
        } else {
            bottom = Swift.max(Swift.min(bottom + dy, 1), top + min)
        }
        return PanelCropRect(left: left, top: top, width: right - left, height: bottom - top)
    }
}
