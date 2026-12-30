import CoreGraphics
import Foundation

/// Giving the picked hold its pull direction or squeeze axis.
extension HoldEditorSession {
    /// What the finger on the photo is asked for; the prompt takes the card's place. Another pick ends it.
    var pickingDirection: HoldDirection? {
        directionPick.flatMap { carded != nil && $0.picks == model.picks ? $0.direction : nil }
    }

    func startDirectionPick(_ direction: HoldDirection) {
        cancelBasePick()
        endStepNotice()
        directionPick = (direction, model.picks)
    }

    /// "Cancel": what a finger still draws is taken back.
    func cancelDirectionPick() {
        cancelDirectionDrag()
        directionPick = nil
    }

    /// One of the four straight ways.
    func setPull(dx: Double, dy: Double) {
        if pickingDirection == .pull || aimsPull, let hold = model.selected {
            model.change(hold.id) { $0.pull = HoldDirection.pull.stored(dx: dx, dy: dy, radius: hold.radius) }
            directionPick = nil
        }
    }

    /// A tap sets a pull toward it; a squeeze is only dragged.
    func aimDirection(at point: CGPoint) {
        guard pickingDirection == .pull, let hold = model.selected,
              let value = HoldDirectionDrag(direction: .pull, hold: hold, start: point).value(at: point, on: photoSize) else {
            return
        }
        model.change(hold.id) { $0.pull = value }
        directionPick = nil
    }

    /// One step of undo, from here until the finger lifts.
    func beginDirectionDrag(at point: CGPoint) -> Bool {
        guard let direction = pickingDirection, let hold = model.selected else {
            return false
        }
        model.beginStep()
        directionDrag = HoldDirectionDrag(direction: direction, hold: hold, start: point)
        return true
    }

    /// The arrow follows the finger; too close, the hold is as before.
    func dragDirection(to point: CGPoint) {
        guard let drag = directionDrag else {
            return
        }
        let value = drag.value(at: point, on: photoSize)
        let key = drag.direction.key
        model.change(drag.hold.id) {
            $0[keyPath: key] = value ?? drag.hold[keyPath: key]
            $0.proposedPull = $0.pull == nil ? drag.hold.proposedPull : nil
        }
        directionDrag?.isSet = value != nil
    }

    /// The finger lifted; with a direction the question is answered.
    func endDirectionDrag() {
        if directionDrag?.isSet == true {
            directionPick = nil
        }
        directionDrag = nil
        model.endStep()
    }

    /// A second finger came: the hold is as before, the question stays.
    func cancelDirectionDrag() {
        if directionDrag != nil {
            directionDrag = nil
            model.cancelStep()
        }
    }
}
