import CoreGraphics
import Foundation

/// The "Pull" tool goes from hold to hold, as the web's: a drag from a hold's middle points it, and while a hold is chosen
/// every tap points that one. Under "Squeeze" a drag across a hold draws a pinch's axis.
extension HoldEditorSession {
    /// How close to a hold's middle, in screen points, a finger starts its pull, and how far beside a hold its squeeze;
    /// less on a hold that is smaller than that on the screen, so that beside it the photo still moves.
    static let pullGrip: CGFloat = 22
    /// The least a small hold is given, for a finger to find it at all.
    static let leastGrip: CGFloat = 8

    /// A tap now gives the chosen hold its pull.
    var aimsPull: Bool {
        tool == .pull && pullMode == .pull && !isToolBusy && model.selected.map { !$0.isNew } == true
    }

    func tapForPull(_ holdId: UUID?, at point: CGPoint) {
        if aimsPull, let hold = model.selected {
            let aim = HoldDirectionDrag(direction: .pull, hold: hold, start: point).value(at: point, on: photoSize)
            if let aim {
                model.change(hold.id) { $0.pull = aim }
            }
        } else if let hold = model.holds.first(where: { $0.id == holdId }), hold.isNew {
            model.notice = HoldEditorText.pullNeedsSave
        } else if holdId != nil || pullMode == .pull {
            // Under "Squeeze" a tap on the bare photo does nothing, as on the web.
            if model.notice == HoldEditorText.pullNeedsSave {
                model.notice = nil
            }
            model.selectedId = holdId
        }
    }

    /// The hold whose pull or squeeze a finger coming down at `point` draws: for a squeeze the front one it is on or just
    /// beside (a pinch on a volume, not the volume; a new one too, which is then refused), else the nearest saved one in
    /// reach.
    func holdToAim(at point: CGPoint) -> EditedHold? {
        let photo = photoSize
        let candidates = shownHolds.filter { pullMode == .squeeze || !$0.isNew }
        if pullMode == .squeeze, let under = front(at: point, of: candidates) {
            return pinch(beside: point, on: under, of: candidates) ?? under
        }
        return nearest(to: point, of: candidates)
    }

    private func front(at point: CGPoint, of holds: [EditedHold]) -> EditedHold? {
        let photo = photoSize
        let spot = CGPoint(x: point.x * photo.width, y: point.y * photo.height)
        return HoldPile.backToFront(holds).last { HoldOutline.outer($0, in: photo).contains(spot) }
    }

    /// The nearest hold in reach that lies over `under`, its middle on it: one that sits there, not a neighbour.
    private func pinch(beside point: CGPoint, on under: EditedHold, of holds: [EditedHold]) -> EditedHold? {
        let photo = photoSize
        let outline = HoldOutline.outer(under, in: photo)
        let over = HoldPile.backToFront(holds).drop { $0.id != under.id }.dropFirst()
        return nearest(to: point, of: over.filter {
            outline.contains(CGPoint(x: $0.x * photo.width, y: $0.y * photo.height))
        })
    }

    private func nearest(to point: CGPoint, of holds: [EditedHold]) -> EditedHold? {
        let photo = photoSize
        let gaps = holds.compactMap { hold in
            let middle = hypot((hold.x - point.x) * photo.width, (hold.y - point.y) * photo.height)
            let radius = hold.radius * photo.width
            let gap = pullMode == .pull ? middle : middle - radius
            return gap <= min(Self.pullGrip, max(radius, Self.leastGrip)) ? (hold: hold, gap: gap) : nil
        }
        return gaps.min { $0.gap < $1.gap }?.hold
    }

    /// The hold is chosen while the finger is on it, so that its arrow goes along.
    func beginPullDrag(at point: CGPoint) -> Bool {
        guard !isToolBusy, let hold = holdToAim(at: point) else {
            return false
        }
        guard !hold.isNew else {
            model.notice = HoldEditorText.pullNeedsSave
            return false
        }
        // Taken back, and after a pull, the chosen hold is as before; a squeeze that is drawn chooses its hold.
        chosenBeforeDrag = .some(model.selectedId)
        model.selectedId = hold.id
        model.beginStep()
        directionDrag = HoldDirectionDrag(direction: pullMode, hold: hold, start: point)
        return true
    }

    func restoreChosen() {
        if let before = chosenBeforeDrag {
            chosenBeforeDrag = nil
            model.selectedId = before
        }
    }
}
