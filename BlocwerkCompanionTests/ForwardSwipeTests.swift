import CoreGraphics
import Testing
@testable import Blocwerk

struct ForwardSwipeTests {
    @Test func theIncomingPageFollowsTheFinger() {
        #expect(ForwardSwipe.shift(width: 400, translation: -100) == 300)
        #expect(ForwardSwipe.shift(width: 400, translation: 50) == 400)
        #expect(ForwardSwipe.shift(width: 400, translation: -600) == 0)
    }

    @Test func aThirdOfTheWidthOrAFlickGoesForward() {
        #expect(ForwardSwipe.commits(width: 390, predicted: -140))
        #expect(!ForwardSwipe.commits(width: 390, predicted: -120))
        #expect(!ForwardSwipe.commits(width: 390, predicted: 80))
    }
}
