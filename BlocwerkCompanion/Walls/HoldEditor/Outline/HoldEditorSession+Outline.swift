import CoreGraphics

/// The Shape tool: the picked hold's outline, point by point. Photo points are 0..1 per axis, as in the session.
extension HoldEditorSession {
    static let threeStay = "Three points have to stay."
    /// How far beside the line a tap still means it, in screen points.
    static let lineReach: CGFloat = 16

    /// The picked hold's points show and can be worked on.
    var isShaping: Bool {
        tool == .shape && !isToolBusy && model.selected != nil
    }

    /// The drag under way. It is over once its hold is let go or has other points: its indices mean nothing there.
    var outlineDrag: OutlineDrag? {
        guard let heldPoint, isShaping, let hold = model.selected, hold.id == heldPoint.holdId,
              OutlinePoints(hold).points.count == heldPoint.from.points.count
        else {
            return nil
        }
        return heldPoint
    }

    func beginPoint(_ index: Int, handles: [Int], at finger: CGPoint) {
        guard isShaping, let hold = model.selected else {
            return
        }
        model.notice = nil
        pickedPoint = index
        heldPoint = OutlineDrag(holdId: hold.id, from: OutlinePoints(hold), index: index, handles: handles, finger: finger)
    }

    func dragPoint(to finger: CGPoint) {
        guard let drag = outlineDrag, let id = model.selectedId else {
            return
        }
        if !drag.hasMoved {
            heldPoint?.hasMoved = true
            model.beginStep()
        }
        model.change(id) { $0.outline = drag.moved(to: finger).shape }
    }

    /// The finger is up: an outline that would cross itself is not taken, and the hold stays as it was.
    func endPoint() {
        defer { heldPoint = nil }
        guard let drag = outlineDrag else {
            if heldPoint?.hasMoved == true {
                model.endStep()
            }
            return
        }
        guard drag.hasMoved, let hold = model.selected else {
            return
        }
        if let problem = Self.problem(hold, OutlinePoints(hold)) {
            model.cancelStep()
            model.notice = problem
        } else {
            model.endStep()
        }
    }

    func cancelPoint() {
        if heldPoint?.hasMoved == true {
            model.cancelStep()
        }
        heldPoint = nil
    }

    /// A tap on the line puts a point there. False when the tap was not on the line.
    func addPoint(near spot: CGPoint, on photo: CGSize) -> Bool {
        guard isShaping, let hold = model.selected,
              let (points, index) = OutlinePoints(hold).adding(near: spot, on: photo, reach: Self.lineReach)
        else {
            return false
        }
        if take(points) {
            pickedPoint = index
        }
        return true
    }

    /// The picked point goes; the photo's size on the screen says which unseen points are beside it.
    func removePoint() {
        endReshaping()
        guard isShaping, let hold = model.selected, let picked = pickedPoint else {
            return
        }
        remove(picked, handles: OutlinePoints(hold).handles(on: photoSize, picked: picked))
    }

    /// A tap of the eraser on a point: that point goes, among the ones that show. The finger has painted nothing.
    func erasePoint(_ index: Int, handles: [Int]) {
        heldStroke = nil
        remove(index, handles: handles)
    }

    private func remove(_ index: Int, handles: [Int]) {
        guard isShaping, let hold = model.selected else {
            return
        }
        guard let next = OutlinePoints(hold).removing(index, handles: handles) else {
            model.notice = Self.threeStay
            return
        }
        if take(next) {
            pickedPoint = nil
        }
    }

    /// Smooth, or with corners again.
    func toggleSmooth() {
        endReshaping()
        guard var hold = model.selected, hold.outline.hasOutline else {
            return
        }
        hold.outline = hold.outline.isSmooth ? hold.outline.cornered : hold.outline.smoothed
        if take(OutlinePoints(hold)) {
            pickedPoint = nil
        }
    }

    func backToCircle() {
        endReshaping()
        model.notice = nil
        pickedPoint = nil
        model.selectedId.map { model.change($0) { $0.outline = .circle } }
    }

    private func take(_ points: OutlinePoints) -> Bool {
        guard let hold = model.selected else {
            return false
        }
        model.notice = Self.problem(hold, points)
        guard model.notice == nil else {
            return false
        }
        model.change(hold.id) { $0.outline = points.shape }
        return true
    }

    private static func problem(_ hold: EditedHold, _ points: OutlinePoints) -> String? {
        OutlineCheck.problem(x: hold.x, y: hold.y, points: points.points, isControl: points.isSmooth)
    }
}
