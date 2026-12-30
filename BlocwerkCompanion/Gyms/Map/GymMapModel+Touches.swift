import CoreGraphics
import Foundation

extension GymMapModel: GymMapMovable {
    private var floorSize: CGSize {
        CGSize(width: floor?.width ?? 0, height: floor?.height ?? 0)
    }

    /// Whether the button back to the whole floor is offered.
    var isAway: Bool {
        guard let home else {
            return false
        }
        return isPart || hypot(viewport.x - home.x, viewport.y - home.y) + abs(viewport.scale - home.scale) * 20 > 6
    }

    /// A floor that is smaller than the free part of the canvas stands in the middle of it, never under the panel.
    private var centring: Centring? {
        floor.map { Centring(box: $0.bounds, insets: freeInsets) }
    }

    func pan(by moved: CGSize) {
        viewport = viewport.panned(by: moved, in: stage, floor: floorSize, centred: centring)
    }

    func zoom(by factor: CGFloat, around p: CGPoint) {
        viewport = viewport.zoomed(
            by: factor, around: p, least: home?.scale ?? 4, in: stage, floor: floorSize, centred: centring)
    }

    /// A dot within reach is answered, with its section opened for the way back. Else the section there opens, and
    /// beside all of them the open one closes.
    func tap(_ p: CGPoint, today: CalendarDay? = nil) -> GymMapDot? {
        guard let picture = picture(today: today) else {
            return nil
        }
        let shown = GymMapDot.tappable(picture.dots, scale: viewport.scale, open: mapOpenId, isFiltered: picture.isFiltered)
        if let dot = GymMapDot.nearest(shown, to: p, in: viewport) {
            // A climber gets the boulder in the panel, the map where it is; a visitor's tap opens its section and its page.
            if isVisitor {
                open(dot.sectionId)
                return dot
            }
            openBoulder(dot)
            return nil
        }
        if let hit = picture.patches.last(where: { GymMapGeometry.contains($0.points, viewport.floor(p)) }) {
            open(hit.id)
        } else if mapOpenId != nil {
            close()
        }
        return nil
    }
}
