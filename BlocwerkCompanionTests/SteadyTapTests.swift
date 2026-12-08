import CoreGraphics
import Testing
@testable import Blocwerk

struct SteadyTapTests {
    @Test func aTouchThatStaysWithinTheSlopIsATap() {
        let start = CGPoint(x: 100, y: 100)
        #expect(TapSlop.staysPut(from: start, to: start))
        #expect(TapSlop.staysPut(from: start, to: CGPoint(x: 106, y: 108)))
        #expect(TapSlop.staysPut(from: start, to: CGPoint(x: 90, y: 100)))
    }

    @Test func aSwipeAcrossIsNot() {
        let start = CGPoint(x: 100, y: 100)
        #expect(!TapSlop.staysPut(from: start, to: CGPoint(x: 111, y: 100)))
        #expect(!TapSlop.staysPut(from: start, to: CGPoint(x: 100, y: 89)))
        #expect(!TapSlop.staysPut(from: start, to: CGPoint(x: 260, y: 104)))
    }

    @Test func theSwipeBackStartsOnlyWithAPageToGoBackTo() {
        #expect(SwipeBackRule.mayBegin(pages: 2, isTransitioning: false))
        #expect(!SwipeBackRule.mayBegin(pages: 1, isTransitioning: false))
        #expect(!SwipeBackRule.mayBegin(pages: 3, isTransitioning: true))
    }
}
