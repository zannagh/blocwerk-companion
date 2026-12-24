import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The magnifier's rule while an outline is edited: it comes with a resting or slow finger and goes with a fast one.
struct PrecisionLensTests {
    /// A finger that is sampled 60 times a second.
    private struct Finger {
        var lens = PrecisionLens()
        var at = CGPoint(x: 100, y: 100)
        var time: TimeInterval = 5
        /// When it was shown or hidden, in milliseconds since the finger came down.
        var changes: [Int] = []

        init() {
            lens.began(at: at, time: time)
        }

        mutating func move(_ speed: CGFloat, for seconds: TimeInterval) {
            for _ in 0..<Int((seconds * 60).rounded()) {
                let was = lens.isShown
                time += 1.0 / 60
                at.x += speed / 60
                speed == 0 ? lens.tick(time: time) : lens.moved(to: at, time: time)
                if lens.isShown != was {
                    changes.append(Int(((time - 5) * 1000).rounded()))
                }
            }
        }
    }

    @Test func aFingerAtRestShowsIt_AfterAMoment() {
        var finger = Finger()
        finger.move(0, for: 0.1)
        #expect(!finger.lens.isShown)
        finger.move(0, for: 0.1)
        #expect(finger.lens.isShown)
        #expect(finger.changes.count == 1)
    }

    @Test func aSlowFingerShowsIt() {
        var finger = Finger()
        finger.move(40, for: 0.3)
        #expect(finger.lens.isShown)
    }

    @Test func aFastFingerNeverShowsIt() {
        var finger = Finger()
        finger.move(500, for: 1)
        #expect(finger.changes.isEmpty)
    }

    @Test func slowAfterFastShowsIt_AndFastHidesItAgain() {
        var finger = Finger()
        finger.move(500, for: 0.5)
        finger.move(30, for: 0.5)
        #expect(finger.lens.isShown)
        finger.move(500, for: 0.3)
        #expect(!finger.lens.isShown)
        #expect(finger.changes.count == 2)
    }

    /// Between the two limits it stays as it is, shown or not.
    @Test func aMiddlingFingerChangesNothing() {
        var hidden = Finger()
        hidden.move(150, for: 1)
        #expect(!hidden.lens.isShown)

        var shown = Finger()
        shown.move(0, for: 0.3)
        shown.move(150, for: 1)
        #expect(shown.lens.isShown)
        #expect(shown.changes.count == 1)
    }

    @Test func aSpeedThatSwaysAroundOneLimit_DoesNotFlicker() {
        var finger = Finger()
        for _ in 0..<20 {
            finger.move(40, for: 0.1)
            finger.move(90, for: 0.1)
        }
        #expect(finger.changes.count <= 1)
    }

    /// One jerk of a frame or two is no fast stroke.
    @Test func aShortJerkDoesNotHideIt() {
        var finger = Finger()
        finger.move(0, for: 0.3)
        finger.move(300, for: 1.0 / 60)
        finger.move(0, for: 0.3)
        #expect(finger.lens.isShown)
        #expect(finger.changes.count == 1)
    }

    /// To and fro on one spot is fast work, though the finger gets nowhere.
    @Test func rubbingIsFast() {
        var finger = Finger()
        for _ in 0..<30 {
            finger.move(600, for: 1.0 / 60)
            finger.move(-600, for: 1.0 / 60)
        }
        #expect(finger.changes.isEmpty)
    }

    @Test func liftingTheFingerHidesItAtOnce_AndTheNextPressStartsAnew() {
        var finger = Finger()
        finger.move(0, for: 0.3)
        finger.lens.ended()
        #expect(!finger.lens.isShown)
        finger.lens.tick(time: finger.time + 1)
        #expect(!finger.lens.isShown)
        finger.lens.began(at: finger.at, time: finger.time + 2)
        finger.lens.tick(time: finger.time + 2.05)
        #expect(!finger.lens.isShown)
        finger.lens.tick(time: finger.time + 2.2)
        #expect(finger.lens.isShown)
    }

    @Test func otherLimitsCount() {
        var lens = PrecisionLens(limits: .init(showAfter: 0.5))
        lens.began(at: .zero, time: 0)
        lens.tick(time: 0.4)
        #expect(!lens.isShown)
        lens.tick(time: 0.6)
        #expect(lens.isShown)
    }
}
