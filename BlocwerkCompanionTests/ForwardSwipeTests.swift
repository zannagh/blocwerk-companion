import CoreGraphics
import Testing
@testable import Blocwerk

struct ForwardSwipeTests {
    @Test func theIncomingPageFollowsTheFinger() {
        #expect(ForwardSwipeMath.shift(width: 400, translation: -100) == 300)
        #expect(ForwardSwipeMath.shift(width: 400, translation: 50) == 400)
        #expect(ForwardSwipeMath.shift(width: 400, translation: -600) == 0)
    }

    @Test func aThirdOfTheWidthOrAFlickGoesForward() {
        #expect(ForwardSwipeMath.commits(width: 390, predicted: -140))
        #expect(!ForwardSwipeMath.commits(width: 390, predicted: -120))
        #expect(!ForwardSwipeMath.commits(width: 390, predicted: 80))
    }
}
