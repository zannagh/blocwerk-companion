import SwiftUI

/// Which part of a floor shows: `scale` is points per unit of the floor, `x` and `y` where its 0,0 lies.
struct GymMapViewport: Equatable, Sendable {
    static let most: CGFloat = 90

    var scale: CGFloat = 10
    var x: CGFloat = 0
    var y: CGFloat = 0

    func screen(_ p: CGPoint) -> CGPoint {
        CGPoint(x: p.x * scale + x, y: p.y * scale + y)
    }

    func floor(_ p: CGPoint) -> CGPoint {
        CGPoint(x: (p.x - x) / scale, y: (p.y - y) / scale)
    }

    /// Shows `box` in the middle of what `insets` leave of the view.
    static func fit(_ box: CGRect, in size: CGSize, insets: EdgeInsets, most: CGFloat) -> GymMapViewport {
        let width = size.width - insets.leading - insets.trailing
        let height = size.height - insets.top - insets.bottom
        let scale = max(0.1, min(width / box.width, height / box.height, most))
        return GymMapViewport(
            scale: scale, x: insets.leading + (width - box.width * scale) / 2 - box.minX * scale,
            y: insets.top + (height - box.height * scale) / 2 - box.minY * scale)
    }

    /// The middle of the view stays on the floor, so the map cannot get lost. A floor smaller than the free part of the
    /// view stands in the middle of that part (see `Centring`), so it cannot drift under a panel.
    func held(in size: CGSize, floor: CGSize, centred: Centring? = nil) -> GymMapViewport {
        var held = self
        held.x = min(size.width / 2, max(size.width / 2 - floor.width * scale, x))
        held.y = min(size.height / 2, max(size.height / 2 - floor.height * scale, y))
        guard let centred else {
            return held
        }
        let (box, insets) = (centred.box, centred.insets)
        let free = CGSize(
            width: size.width - insets.leading - insets.trailing, height: size.height - insets.top - insets.bottom)
        // A larger floor keeps the middle of the free part on it, not the middle of the view: that may lie under the panel.
        let middle = CGPoint(x: insets.leading + free.width / 2, y: insets.top + free.height / 2)
        held.x = min(middle.x - box.minX * scale, max(middle.x - box.maxX * scale, x))
        held.y = min(middle.y - box.minY * scale, max(middle.y - box.maxY * scale, y))
        if box.width * scale <= free.width {
            held.x = insets.leading + (free.width - box.width * scale) / 2 - box.minX * scale
        }
        if box.height * scale <= free.height {
            held.y = insets.top + (free.height - box.height * scale) / 2 - box.minY * scale
        }
        return held
    }

    func panned(by moved: CGSize, in size: CGSize, floor: CGSize, centred: Centring? = nil) -> GymMapViewport {
        GymMapViewport(scale: scale, x: x + moved.width, y: y + moved.height).held(in: size, floor: floor, centred: centred)
    }

    /// Zooms around `p`; `least` is the scale of the whole floor where that is small.
    func zoomed(
        by factor: CGFloat, around p: CGPoint, least: CGFloat, in size: CGSize, floor: CGSize, centred: Centring? = nil
    ) -> GymMapViewport {
        let next = max(min(4, least), min(Self.most, scale * factor))
        let k = next / scale
        return GymMapViewport(scale: next, x: p.x - (p.x - x) * k, y: p.y - (p.y - y) * k)
            .held(in: size, floor: floor, centred: centred)
    }
}
