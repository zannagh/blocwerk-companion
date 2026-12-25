import SwiftUI
import UIKit

/// The Shape tool on the stage: a finger that comes down on a point takes it at once, so the magnifier can come before
/// anything has moved; elsewhere the fingers do what they always do. With the brush or the eraser one finger paints
/// wherever it comes down.
extension HoldStageView {
    /// How far from a point a finger still means it.
    static let pointReach: CGFloat = 26
    /// The eraser's is shorter: beside a point its tap still paints.
    static let eraserReach: CGFloat = 14
    /// A finger that moved less than this without the magnifier only picks the point.
    static let pointSlop: CGFloat = 8
    /// A finger paints once it moved this far, or when it lifts: until then a second one may come.
    static let brushSlop: CGFloat = 4

    func addPointPress() {
        pointPress.minimumPressDuration = 0
        pointPress.allowableMovement = .greatestFiniteMagnitude
        pointPress.delegate = self
        pointPress.addTarget(self, action: #selector(pressedPoint))
        addGestureRecognizer(pointPress)
    }

    /// The points that show, those of the drag under way while there is one.
    var handles: [Int] {
        let hasPoints = state.outlineTool == .points || state.outlineTool == .eraser
        guard state.showsPoints, hasPoints, let viewport, let hold = state.picked else {
            return []
        }
        return session.outlineDrag?.handles ?? OutlinePoints(hold).handles(on: viewport.size, picked: state.pickedPoint)
    }

    func handle(at point: CGPoint, within reach: CGFloat = pointReach) -> Int? {
        guard let viewport, let hold = state.picked else {
            return nil
        }
        let points = OutlinePoints(hold)
        let near = handles.map { index in
            let spot = viewport.screen(points.spot(index))
            return (index: index, distance: hypot(spot.x - point.x, spot.y - point.y))
        }
        return near.min { $0.distance < $1.distance }.flatMap { $0.distance <= reach ? $0.index : nil }
    }

    /// Whether a finger here works on the outline.
    func takesOutline(at point: CGPoint) -> Bool {
        state.showsPoints && state.outlineTool != .points || handle(at: point) != nil
    }

    @objc func pressedPoint(_ press: UILongPressGestureRecognizer) {
        let point = press.location(in: self)
        switch press.state {
        case .began:
            settle()
            beginPress(at: point)
        case .changed:
            movePress(to: point)
        case .ended:
            session.endPoint()
            if !erasePoint() {
                session.endBrush(at: point)
            }
            session.endTilt()
            endPress()
        default:
            session.cancelReshaping()
            endPress()
        }
    }

    private func beginPress(at point: CGPoint) {
        guard let viewport else {
            return
        }
        switch state.outlineTool {
        case .points:
            if let index = handle(at: point) {
                session.beginPoint(index, handles: handles, at: viewport.normalized(point))
            }
        case .brush, .eraser:
            session.beginBrush(at: point, in: viewport)
        case .tilt:
            session.beginTilt(at: viewport.normalized(point))
        }
        guard session.isReshaping else {
            return
        }
        pressStart = point
        finger = point
        // A tilt has no spot to aim at.
        if session.outlineTilt == nil {
            lens.began(at: point) { [weak self] in self?.showLens() }
        }
        follow()
    }

    private func movePress(to point: CGPoint) {
        // A second finger may have taken it back meanwhile.
        guard let viewport, let start = pressStart, session.isReshaping else {
            return
        }
        finger = point
        lens.moved(to: point)
        let way = hypot(point.x - start.x, point.y - start.y)
        if let drag = session.outlineDrag, drag.hasMoved || way >= Self.pointSlop || (lens.isShown && way >= 1) {
            session.dragPoint(to: viewport.normalized(point))
        } else if let stroke = session.outlineStroke, stroke.hasPainted || way >= Self.brushSlop {
            session.paint(to: point)
        } else if let tilt = session.outlineTilt, tilt.hasMoved || way >= Self.brushSlop {
            session.tilt(to: viewport.normalized(point))
        }
        showBrush()
        showLens()
    }

    /// A tap of the eraser on a point that shows removes it; false when the finger painted or was beside every point.
    private func erasePoint() -> Bool {
        guard state.outlineTool == .eraser, session.outlineStroke?.hasPainted == false, let start = pressStart,
              let index = handle(at: start, within: Self.eraserReach)
        else {
            return false
        }
        session.erasePoint(index, handles: handles)
        return true
    }

    func endPress() {
        lens.ended()
        pressStart = nil
        follow()
    }

    /// A tap while the points show: on the line it adds one, beside it the picked one is let go. False when it means
    /// something else.
    func tapOutline(at point: CGPoint, in viewport: StageViewport) -> Bool {
        if session.addPoint(near: viewport.normalized(point), on: viewport.size) {
            return true
        }
        guard session.pickedPoint != nil else {
            return false
        }
        session.pickedPoint = nil
        return true
    }

    func showPoints(_ viewport: StageViewport) {
        // A button took the drag from the finger, which is still down: the magnifier goes, and what it does is over.
        if pressStart != nil, !session.isReshaping {
            lens.ended()
            pressStart = nil
        }
        guard state.showsPoints, let hold = state.picked else {
            pointsLayer.isHidden = true
            return
        }
        let points = OutlinePoints(hold), shown = handles
        let picked = state.pickedPoint.flatMap { shown.contains($0) ? $0 : nil }
        pointsLayer.show(
            HoldOutline.path(hold, in: viewport.size).offsetBy(dx: viewport.origin.x, dy: viewport.origin.y).cgPath,
            dots: shown.filter { $0 != picked }.map { viewport.screen(points.spot($0)) },
            picked: picked.map { viewport.screen(points.spot($0)) },
            radius: state.outlineTool == .eraser ? OutlinePointsLayer.aimDot : OutlinePointsLayer.dot,
            accent: UIColor(Color.bwAccent).resolvedColor(with: traitCollection).cgColor)
        showBrush()
        showLens()
    }

    /// The brush under the finger, as large as it paints, or in the middle while its size is set.
    private func showBrush() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let isUnderFinger = session.outlineStroke != nil
        pointsLayer.showBrush(
            at: isUnderFinger ? finger : CGPoint(x: bounds.midX, y: bounds.midY),
            radius: isUnderFinger ? session.outlineStroke?.radius : state.brushPreview, erases: state.outlineTool == .eraser)
        CATransaction.commit()
    }

    func showLens() {
        guard let viewport, let photo, let hold = state.picked else {
            return
        }
        if let drag = session.outlineDrag {
            lens.view.show(photo, hold: hold, aim: OutlinePoints(hold).spot(drag.index), shown: viewport.size)
            lens.place(over: self, finger: finger, reach: OutlinePointsLayer.pickedDot)
        } else if let stroke = session.outlineStroke {
            lens.view.show(photo, hold: hold, aim: viewport.normalized(finger), shown: viewport.size, brush: stroke.radius)
            lens.place(over: self, finger: finger, reach: stroke.radius)
        }
    }
}
