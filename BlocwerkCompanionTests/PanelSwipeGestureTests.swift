import Testing
import UIKit
@testable import Blocwerk

/// What the swipe over a boulder's photo makes of the finger's way: it counts from where the finger came down.
@MainActor
struct PanelSwipeGestureTests {
    private let swipe = PanelSwipeGesture.Coordinator()

    /// The first movement is 60 points, and only from there on does the pan count its translation.
    private func pan(from start: CGPoint, to end: CGPoint, velocity: CGPoint = CGPoint(x: 300, y: 0)) -> SwipePan {
        let pan = SwipePan(target: nil, action: nil)
        #expect(swipe.gestureRecognizer(pan, shouldReceive: SwipeTouch(at: start)))
        pan.fingers = 1
        pan.spot = end
        pan.moved = CGPoint(x: end.x - start.x - 60, y: end.y - start.y)
        pan.speed = velocity
        return pan
    }

    private func step(_ pan: UIPanGestureRecognizer) -> Int? {
        let way = swipe.swipe(of: pan)
        return PanelSwipe.step(
            translation: way.translation, predicted: way.predicted, allowsVertical: false, startX: way.startX)?.dCol
    }

    @Test func aShortFastSwipeSteps() {
        let pan = pan(from: CGPoint(x: 100, y: 400), to: CGPoint(x: 180, y: 400))
        #expect(swipe.swipe(of: pan).translation == CGSize(width: 80, height: 0))
        #expect(step(pan) == -1)
    }

    @Test func aFlickCountsWithItsSpeed() {
        let start = CGPoint(x: 100, y: 400), end = CGPoint(x: 160, y: 400)
        #expect(step(pan(from: start, to: end, velocity: CGPoint(x: 1000, y: 0))) == -1)
        #expect(step(pan(from: start, to: end, velocity: .zero)) == nil)
    }

    /// Known only at 70 points, but it came down in the strip of the swipe back.
    @Test func aSwipeFromTheLeftEdgeIsTheSwipeBacks() {
        #expect(step(pan(from: CGPoint(x: 10, y: 400), to: CGPoint(x: 210, y: 400))) == nil)
    }

    @Test func aSecondFingerIsNotTheStart() {
        let pan = pan(from: CGPoint(x: 100, y: 400), to: CGPoint(x: 180, y: 400))
        #expect(swipe.gestureRecognizer(pan, shouldReceive: SwipeTouch(at: CGPoint(x: 170, y: 400))))
        #expect(step(pan) == -1)
    }

    @Test func itBeginsOnlySidewaysAndNotUnderTheMagnifier() {
        let sideways = pan(from: .zero, to: .zero, velocity: CGPoint(x: 900, y: 200))
        let up = pan(from: .zero, to: .zero, velocity: CGPoint(x: 200, y: -5000))
        #expect(swipe.gestureRecognizerShouldBegin(sideways))
        #expect(!swipe.gestureRecognizerShouldBegin(up))
        swipe.allowsVertical = true
        #expect(swipe.gestureRecognizerShouldBegin(up))
        swipe.mayBegin = { false }
        #expect(!swipe.gestureRecognizerShouldBegin(sideways))
    }
}

private final class SwipeTouch: UITouch {
    private let spot: CGPoint

    init(at spot: CGPoint) {
        self.spot = spot
        super.init()
    }

    override func location(in view: UIView?) -> CGPoint {
        spot
    }
}

private final class SwipePan: UIPanGestureRecognizer {
    var fingers = 0
    var spot = CGPoint.zero
    var moved = CGPoint.zero
    var speed = CGPoint.zero

    override var numberOfTouches: Int {
        fingers
    }

    override func location(in view: UIView?) -> CGPoint {
        spot
    }

    override func translation(in view: UIView?) -> CGPoint {
        moved
    }

    override func velocity(in view: UIView?) -> CGPoint {
        speed
    }
}
