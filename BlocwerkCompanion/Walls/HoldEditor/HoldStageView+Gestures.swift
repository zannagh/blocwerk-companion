import UIKit

/// One finger: the tool's drag if it starts on the picked hold, else it moves the photo. Two fingers always move and
/// zoom, and take back a drag that had begun. A finger that rests first brings the magnifier.
extension HoldStageView: UIGestureRecognizerDelegate {
    func addGestures() {
        let pan = UIPanGestureRecognizer(target: self, action: #selector(panned))
        pan.maximumNumberOfTouches = 2
        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched))
        for gesture in [pan, pinch] {
            gesture.delegate = self
            addGestureRecognizer(gesture)
        }
        addPointPress()
        addLoupePress()
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
    }

    /// Moving and zooming go together. A drag is never also a tap: a short one would unpick the hold it has just moved.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        gestureRecognizer.view === other.view && !(other is UITapGestureRecognizer)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if gestureRecognizer === pointPress {
            // Two fingers that only rest and lift again paint nothing.
            if session.outlineStroke != nil || session.outlineTilt != nil {
                session.cancelReshaping()
                endPress()
                return false
            }
            return pointPress.numberOfTouches == 0 && takesOutline(at: touch.location(in: self))
        }
        if gestureRecognizer.name == Self.loupeName {
            return loupeReceives(gestureRecognizer, at: touch.location(in: self))
        }
        if gestureRecognizer is UIPanGestureRecognizer, gestureRecognizer.numberOfTouches == 0 {
            touchStart = touch.location(in: self)
        }
        return true
    }

    @objc func panned(_ pan: UIPanGestureRecognizer) {
        let point = pan.location(in: self)
        let moved = pan.translation(in: self)
        switch pan.state {
        case .began:
            begin(at: touchStart ?? CGPoint(x: point.x - moved.x, y: point.y - moved.y), fingers: pan.numberOfTouches)
            move(to: point, by: moved)
        case .changed:
            if pan.numberOfTouches > 1 {
                takeBackDrag()
            }
            move(to: point, by: moved)
        case .ended:
            finish()
        default:
            takeBackDrag()
            finish()
        }
        pan.setTranslation(.zero, in: self)
    }

    @objc private func pinched(_ pinch: UIPinchGestureRecognizer) {
        switch pinch.state {
        case .began, .changed:
            stopFlight()
            takeBackDrag()
            isMoving = true
            if var zoomed = viewport {
                zoomed.zoom(to: zoomed.zoom * pinch.scale, about: pinch.location(in: self))
                viewport = zoomed
            }
            pinch.scale = 1
            follow()
        default:
            finish()
        }
    }

    private func begin(at start: CGPoint, fingers: Int) {
        stopFlight()
        guard fingers == 1, !session.isReshaping, let viewport else {
            return
        }
        let onPicked = state.picked.map { HoldHitTest.hold(at: start, in: [$0], viewport: viewport) != nil } ?? false
        isDragging = session.beginDrag(at: viewport.normalized(start), onPicked: onPicked)
    }

    private func move(to point: CGPoint, by delta: CGPoint) {
        // The finger is on the outline, or moves the magnifier's cross: the photo stays.
        guard !session.isReshaping, !lens.isResting, let viewport else {
            return
        }
        if isDragging {
            session.drag(to: viewport.normalized(point))
        } else {
            isMoving = true
            self.viewport?.pan(by: delta)
            follow()
        }
    }

    private func takeBackDrag() {
        endLoupe()
        if session.isReshaping {
            session.cancelReshaping()
            endPress()
        }
        if isDragging {
            isDragging = false
            session.cancelDrag()
        }
    }

    /// The fingers lifted: the drag ends, and the holds are drawn sharp where the photo now is.
    private func finish() {
        if isDragging {
            isDragging = false
            session.endDrag()
        }
        if isMoving {
            isMoving = false
            redrawHolds()
            follow()
        }
    }

    @objc private func tapped(_ tap: UITapGestureRecognizer) {
        settle()
        self.tap(at: tap.location(in: self))
    }

    func tap(at point: CGPoint) {
        guard let viewport else {
            return
        }
        if state.showsPoints, tapOutline(at: point, in: viewport) {
            return
        }
        let hit = HoldHitTest.hold(at: point, in: state.tappable, viewport: viewport)
        // A double tap on empty photo comes closer (not while adding or aiming a pull, where each tap counts).
        let isAiming = session.tool == .add || session.pickingDirection == .pull || session.aimsPull
        if hit == nil, !isAiming, !session.isToolBusy, Date.now.timeIntervalSince(lastTap) < 0.3 {
            lastTap = .distantPast
            var closer = viewport
            closer.zoom(to: viewport.zoom * 2.2, about: point)
            fly(to: closer)
            return
        }
        lastTap = .now
        // Beside the outline the hold stays picked: a tap that just missed must not end the work on it.
        if state.showsPoints, hit == nil {
            return
        }
        session.tap(hit?.id, at: viewport.normalized(point))
    }
}
