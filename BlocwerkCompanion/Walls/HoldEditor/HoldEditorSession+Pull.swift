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

    /// The hold whose pull or squeeze a finger coming down at `point` draws: of the saved ones, for a squeeze the front
    /// one it is on (a pinch on a volume, not the volume), else the nearest in reach.
    func holdToAim(at point: CGPoint) -> EditedHold? {
        let photo = photoSize
        let saved = shownHolds.filter { !$0.isNew }
        if pullMode == .squeeze {
            let spot = CGPoint(x: point.x * photo.width, y: point.y * photo.height)
            if let on = HoldPile.backToFront(saved).last(where: { HoldOutline.outer($0, in: photo).contains(spot) }) {
                return on
            }
        }
        let gaps = saved.compactMap { hold in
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
