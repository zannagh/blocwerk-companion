import CoreGraphics
import Testing
@testable import Blocwerk

struct SwipeRowMathTests {
    @Test func onlyASidewaysLeftDragAwayFromTheEdgeStartsIt() {
        let left = CGVector(dx: -300, dy: 40)
        #expect(SwipeRowMath.mayBegin(startX: 200, velocity: left, isOpen: false))
        // The swipe back's strip belongs to the swipe back.
        #expect(!SwipeRowMath.mayBegin(startX: 10, velocity: left, isOpen: false))
        // Up and down scrolls the page.
        #expect(!SwipeRowMath.mayBegin(startX: 200, velocity: CGVector(dx: -40, dy: 300), isOpen: false))
        // Right only closes an open row.
        #expect(!SwipeRowMath.mayBegin(startX: 200, velocity: CGVector(dx: 300, dy: 0), isOpen: false))
        #expect(SwipeRowMath.mayBegin(startX: 200, velocity: CGVector(dx: 300, dy: 0), isOpen: true))
    }

    @Test func theRowFollowsTheFingerUpToTheBinThenSlower() {
        #expect(SwipeRowMath.offset(translation: -40, wasOpen: false) == -40)
        #expect(SwipeRowMath.offset(translation: 30, wasOpen: false) == 0)
        #expect(SwipeRowMath.offset(translation: -SwipeRowMath.reveal - 30, wasOpen: false) == -SwipeRowMath.reveal - 10)
        #expect(SwipeRowMath.offset(translation: 20, wasOpen: true) == -SwipeRowMath.reveal + 20)
    }

    @Test func lettingGoPastHalfTheBinOrFlickingLeavesItOpen() {
        #expect(SwipeRowMath.opens(translation: -50, velocity: 0, wasOpen: false))
        #expect(!SwipeRowMath.opens(translation: -20, velocity: 0, wasOpen: false))
        #expect(SwipeRowMath.opens(translation: -20, velocity: -400, wasOpen: false))
        #expect(!SwipeRowMath.opens(translation: 50, velocity: 0, wasOpen: true))
    }
}
