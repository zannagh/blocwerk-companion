import SwiftUI

/// What `ZoomableArea` shows of its content right now, live through a pinch or a pan: the zoom (1 is the fitted
/// photo) and the visible part, as shares of the content.
struct ZoomViewport: Equatable {
    var zoom: CGFloat = 1
    var visible = CGRect(x: 0, y: 0, width: 1, height: 1)

    /// The visible part of content laid out at `size`, shifted by `offset` inside a frame of `base`.
    static func of(base: CGSize, size: CGSize, offset: CGSize) -> ZoomViewport {
        guard size.width > 0, size.height > 0 else {
            return ZoomViewport()
        }
        let x = ((size.width - base.width) / 2 - offset.width) / size.width
        let y = ((size.height - base.height) / 2 - offset.height) / size.height
        return ZoomViewport(
            zoom: size.width / max(base.width, 1),
            visible: CGRect(x: x, y: y, width: base.width / size.width, height: base.height / size.height))
    }

    /// The content's point (as shares of it) under a point of the frame of `base`.
    func share(at point: CGPoint, in base: CGSize) -> CGPoint {
        CGPoint(
            x: visible.minX + point.x / max(base.width, 1) * visible.width,
            y: visible.minY + point.y / max(base.height, 1) * visible.height)
    }
}

extension EnvironmentValues {
    @Entry var zoomViewport = ZoomViewport()
}
