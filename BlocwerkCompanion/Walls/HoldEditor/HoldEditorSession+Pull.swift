import CoreGraphics
import Foundation

/// The "Pull" tool goes from hold to hold, as the web's: a drag from a hold's middle points it, and while a hold is chosen
/// every tap points that one. Under "Squeeze" a drag across a hold draws a pinch's axis.
extension HoldEditorSession {
    /// How close to a hold's middle, in screen points, a finger starts its pull; and how far beside a hold its squeeze.
    static let pullGrip: CGFloat = 22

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
        } else {
            model.selectedId = holdId
        }
    }

    /// The hold whose pull or squeeze a finger coming down at `point` draws: the nearest saved one in reach.
    func holdToAim(at point: CGPoint) -> EditedHold? {
        let photo = photoSize
        let gaps = shownHolds.filter { !$0.isNew }.map { hold in
            let middle = hypot((hold.x - point.x) * photo.width, (hold.y - point.y) * photo.height)
            return (hold: hold, gap: pullMode == .pull ? middle : middle - hold.radius * photo.width)
        }
        return gaps.filter { $0.gap <= Self.pullGrip }.min { $0.gap < $1.gap }?.hold
    }

    /// The hold is chosen while the finger is on it, so that its arrow goes along.
    func beginPullDrag(at point: CGPoint) -> Bool {
        guard !isToolBusy, let hold = holdToAim(at: point) else {
            return false
        }
        // A pull's drag leaves the chosen hold as it was; a squeeze's chooses the one it was drawn on.
        chosenBeforeDrag = pullMode == .pull ? .some(model.selectedId) : nil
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
