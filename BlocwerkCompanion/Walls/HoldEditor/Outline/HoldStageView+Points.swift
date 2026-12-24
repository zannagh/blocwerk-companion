import SwiftUI
import UIKit

/// The Shape tool's points on the stage: a finger that comes down on one takes it at once, so the magnifier can come
/// before anything has moved; elsewhere the fingers do what they always do.
extension HoldStageView {
    /// How far from a point a finger still means it.
    static let pointReach: CGFloat = 26
    /// A finger that moved less than this without the magnifier only picks the point.
    static let pointSlop: CGFloat = 8

    func addPointPress() {
        pointPress.minimumPressDuration = 0
        pointPress.allowableMovement = .greatestFiniteMagnitude
        pointPress.delegate = self
        pointPress.addTarget(self, action: #selector(pressedPoint))
        addGestureRecognizer(pointPress)
    }

    /// The points that show, those of the drag under way while there is one.
    var handles: [Int] {
        guard state.showsPoints, let viewport, let hold = state.picked else {
            return []
        }
        return session.outlineDrag?.handles ?? OutlinePoints(hold).handles(on: viewport.size, picked: state.pickedPoint)
    }

    func handle(at point: CGPoint) -> Int? {
        guard let viewport, let hold = state.picked else {
            return nil
        }
        let points = OutlinePoints(hold)
        let near = handles.map { index in
            let spot = viewport.screen(points.spot(index))
            return (index: index, distance: hypot(spot.x - point.x, spot.y - point.y))
        }
        return near.min { $0.distance < $1.distance }.flatMap { $0.distance <= Self.pointReach ? $0.index : nil }
    }

    @objc func pressedPoint(_ press: UILongPressGestureRecognizer) {
        let point = press.location(in: self)
        switch press.state {
        case .began:
            settle()
            guard let viewport, let index = handle(at: point) else {
                return
            }
            session.beginPoint(index, handles: handles, at: viewport.normalized(point))
            pressStart = point
            finger = point
            lens.began(at: point) { [weak self] in self?.showLens() }
        case .changed:
            // A second finger may have taken the drag back meanwhile.
            guard let viewport, let start = pressStart, let drag = session.outlineDrag else {
                return
            }
            finger = point
            lens.moved(to: point)
            let way = hypot(point.x - start.x, point.y - start.y)
            if drag.hasMoved || way >= Self.pointSlop || (lens.isShown && way >= 1) {
                session.dragPoint(to: viewport.normalized(point))
            }
            showLens()
        case .ended:
            session.endPoint()
            endPress()
        default:
            session.cancelPoint()
            endPress()
        }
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
        if pressStart != nil, session.outlineDrag == nil {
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
            accent: UIColor(Color.bwAccent).resolvedColor(with: traitCollection).cgColor)
        showLens()
    }

    func showLens() {
        guard let drag = session.outlineDrag, let viewport, let photo, let hold = state.picked else {
            return
        }
        lens.view.show(photo, hold: hold, aim: OutlinePoints(hold).spot(drag.index), shown: viewport.size)
        lens.place(over: self, finger: finger, reach: OutlinePointsLayer.pickedDot)
    }
}
