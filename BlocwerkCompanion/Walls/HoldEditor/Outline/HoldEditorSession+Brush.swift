import CoreGraphics

/// The Shape tool's brush and eraser: one stroke is one step.
extension HoldEditorSession {
    static let brushRadii: ClosedRange<CGFloat> = 6...44
    static let startOnHold = "Start on the hold: the brush adds to it."
    static let startAtEdge = "Start at the edge: the eraser takes away from there."
    static let somethingStays = "Something of the hold has to stay."

    /// A finger is on the outline, with any of its tools.
    var isReshaping: Bool {
        outlineDrag != nil || outlineStroke != nil || outlineTilt != nil
    }

    /// The stroke under way. It is over once its hold is let go or has got another outline than the stroke's.
    var outlineStroke: OutlineStroke? {
        guard let heldStroke, isShaping, let hold = model.selected, hold.id == heldStroke.holdId, hold.outline == heldStroke.outline else {
            return nil
        }
        return heldStroke
    }

    func beginBrush(at finger: CGPoint, in viewport: StageViewport) {
        guard isShaping, outlineTool == .brush || outlineTool == .eraser, let hold = model.selected else {
            return
        }
        model.notice = nil
        heldStroke = OutlineStroke(on: hold, in: viewport, radius: brushRadius, subtracts: outlineTool == .eraser, at: finger)
    }

    func paint(to finger: CGPoint) {
        guard var stroke = outlineStroke, let id = model.selectedId else {
            return
        }
        if !stroke.hasPainted {
            model.beginStep()
        }
        stroke.paint(to: finger)
        heldStroke = stroke
        model.change(id) { $0.outline = stroke.outline }
    }

    /// The finger is up. A tap has painted one spot.
    func endBrush(at finger: CGPoint? = nil) {
        if let finger, outlineStroke?.hasPainted == false {
            paint(to: finger)
        }
        defer { heldStroke = nil }
        guard let stroke = outlineStroke, let hold = model.selected else {
            if heldStroke?.hasPainted == true {
                model.endStep()
            }
            return
        }
        guard stroke.hasPainted else {
            return
        }
        if let problem = Self.problem(stroke, hold) {
            model.cancelStep()
            model.notice = problem
        } else {
            model.endStep()
        }
    }

    /// A button does something else now: what the finger did so far counts, what it still does does not.
    func endReshaping() {
        endPoint()
        endBrush()
        endTilt()
    }

    /// A second finger came, or the gesture was taken away: the outline is what it was.
    func cancelReshaping() {
        cancelPoint()
        cancelTilt()
        if heldStroke?.hasPainted == true {
            model.cancelStep()
        }
        heldStroke = nil
    }

    private static func problem(_ stroke: OutlineStroke, _ hold: EditedHold) -> String? {
        guard !stroke.isEmpty else {
            return somethingStays
        }
        guard stroke.hasChanged else {
            return stroke.subtracts ? startAtEdge : startOnHold
        }
        return OutlineCheck.problem(x: hold.x, y: hold.y, points: hold.outline.points ?? [], isControl: false)
    }
}
