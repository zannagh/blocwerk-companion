import SwiftUI
import Testing
@testable import Blocwerk

@MainActor
struct ZoomSettledTests {
    /// Just above the whole photo is the whole photo; from a zoom the eye can see on, the pinch's own.
    @Test(arguments: [(0.4, 1), (1, 1), (1.02, 1), (1.049, 1), (1.06, 1.06), (2.5, 2.5), (9, 5)] as [(CGFloat, CGFloat)])
    func aPinchEndsOnTheWholePhotoOrWhereItWas(pinched: CGFloat, settled: CGFloat) {
        #expect(ZoomableArea<EmptyView>.settled(pinched) == settled)
    }
}
