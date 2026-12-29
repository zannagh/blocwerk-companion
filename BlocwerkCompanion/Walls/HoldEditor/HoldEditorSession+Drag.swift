import CoreGraphics
import Foundation

/// A finger's drag that is the tool's: moving the picked hold, drawing a cut, or giving a direction.
extension HoldEditorSession {
    /// The holds that move along with the one being dragged.
    var carried: Set<UUID> {
        drag.map { Set($0.carried.keys) } ?? []
    }

    /// Whether the finger's drag is the tool's: a direction that is asked for, drawing a cut, or moving the picked hold it
    /// starts on. Else it moves the photo.
    func beginDrag(at point: CGPoint, onPicked: Bool) -> Bool {
        if pickingDirection != nil {
            return beginDirectionDrag(at: point)
        }
        if tool == .pull {
            return beginPullDrag(at: point)
        }
        if isToolBusy {
            // The finger's first points come before the drag is known as one: the cut starts where the finger did.
            if isDrawing {
                tools?.clearStroke()
                tools?.draw(NormalizedPoint(x: point.x, y: point.y))
            }
            return isDrawing
        }
        guard tool == .select, onPicked, pickingBase == nil, let hold = model.selected else {
            return false
        }
        model.beginStep()
        let above = Set(HoldPile(model.holds).above(hold.id))
        let carried = model.holds.filter { above.contains($0.id) }.map { ($0.id, CGPoint(x: $0.x, y: $0.y)) }
        drag = (CGPoint(x: hold.x, y: hold.y), point, Dictionary(carried) { first, _ in first })
        return true
    }

    func drag(to point: CGPoint) {
        if directionDrag != nil {
            dragDirection(to: point)
        } else if isDrawing {
            tools?.draw(NormalizedPoint(x: point.x, y: point.y))
        } else if let drag, let id = model.selectedId {
            let shift = CGVector(dx: point.x - drag.finger.x, dy: point.y - drag.finger.y)
            let moved = move(id, from: drag.hold, by: shift)
            // What sits on it goes as far as it really went, not as far as the finger.
            for (other, start) in drag.carried {
                move(other, from: start, by: moved)
            }
        }
    }

    /// Puts a hold that far from where it was, but not off the photo; returns how far that is.
    @discardableResult
    private func move(_ id: UUID, from start: CGPoint, by shift: CGVector) -> CGVector {
        let x = min(max(start.x + shift.dx, 0), 1)
        let y = min(max(start.y + shift.dy, 0), 1)
        model.change(id) { ($0.x, $0.y) = (x, y) }
        return CGVector(dx: x - start.x, dy: y - start.y)
    }

    func endDrag() {
        if let direction = directionDrag?.direction {
            let isSet = directionDrag?.isSet == true
            endDirectionDrag()
            // A squeeze chooses its hold once it has an axis.
            if tool == .pull, direction == .squeeze, isSet {
                chosenBeforeDrag = nil
            }
            restoreChosen()
            return
        }
        if let tools, isDrawing {
            Task { await tools.endStroke() }
        }
        endDragging()
    }

    /// Undo, redo, a save and another tool: a drag a finger still holds ends, and so does the question for a direction.
    func endMove() {
        directionDrag = nil
        directionPick = nil
        endDragging()
        restoreChosen()
    }

    private func endDragging() {
        endReshaping()
        drag = nil
        model.endStep()
    }

    /// A second finger came: the hold goes back, the cut is dropped.
    func cancelDrag() {
        if directionDrag != nil {
            cancelDirectionDrag()
            restoreChosen()
            return
        }
        if isDrawing {
            tools?.clearStroke()
        }
        drag = nil
        model.cancelStep()
    }

    private var isDrawing: Bool {
        if case .drawing = tools?.step {
            return true
        }
        return false
    }
}
