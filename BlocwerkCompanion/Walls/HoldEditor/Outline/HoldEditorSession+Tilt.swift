import CoreGraphics

/// The Shape tool's tilt: one drag is one step.
extension HoldEditorSession {
    /// The drag under way. It is over once its hold is let go or has got another outline than the drag's.
    var outlineTilt: OutlineTilt? {
        guard let heldTilt, isShaping, let hold = model.selected,
              hold.id == heldTilt.holdId, hold.outline == heldTilt.outline
        else {
            return nil
        }
        return heldTilt
    }

    func beginTilt(at finger: CGPoint) {
        guard isShaping, outlineTool == .tilt, let hold = model.selected else {
            return
        }
        model.notice = nil
        heldTilt = OutlineTilt(on: hold, at: finger)
    }

    func tilt(to finger: CGPoint) {
        guard var tilt = outlineTilt, let shape = tilt.shape(for: finger) else {
            return
        }
        if !tilt.hasMoved {
            model.beginStep()
        }
        tilt.hasMoved = true
        tilt.outline = shape
        heldTilt = tilt
        model.change(tilt.holdId) { $0.outline = shape }
    }

    /// The finger is up: an outline that would cross itself is not taken, and the hold stays as it was.
    func endTilt() {
        defer { heldTilt = nil }
        guard let tilt = outlineTilt, let hold = model.selected else {
            if heldTilt?.hasMoved == true {
                model.endStep()
            }
            return
        }
        guard tilt.hasMoved else {
            return
        }
        let points = OutlinePoints(hold)
        if let problem = OutlineCheck.problem(x: hold.x, y: hold.y, points: points.points, isControl: points.isSmooth) {
            model.cancelStep()
            model.notice = problem
        } else {
            model.endStep()
        }
    }

    func cancelTilt() {
        if heldTilt?.hasMoved == true {
            model.cancelStep()
        }
        heldTilt = nil
    }
}
