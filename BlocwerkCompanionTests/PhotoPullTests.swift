import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

struct PhotoPullTests {
    private let way = CGSize(width: 80, height: 10)

    private func free(_ offset: CGSize) -> CGSize {
        offset
    }

    @Test func aPullMovesThePhotoAndLeavesItThere() {
        var place = PhotoPull()
        let begins = place.pulled(CGSize(width: 5, height: 0), drag: nil, clamp: free)
        let beginsAgain = place.pulled(way, drag: nil, clamp: free)
        #expect(begins && !beginsAgain)
        #expect(place.shift(drag: nil) == way)
        place.pullEnded(drag: nil, clamp: free)
        #expect(place.shift(drag: nil) == way)
    }

    /// Pinched out to the whole photo, it sits in its frame, whichever of pinch and pull ends first.
    @Test(arguments: [true, false])
    func pinchedAllTheWayOutThePhotoIsBack(pinchEndsFirst: Bool) {
        var place = PhotoPull()
        _ = place.pulled(way, drag: nil, clamp: free)
        if pinchEndsFirst {
            place.reset()
            #expect(place.shift(drag: nil) == .zero)
            _ = place.pulled(CGSize(width: 120, height: 0), drag: nil, clamp: free)
            #expect(place.shift(drag: nil) == .zero)
            place.pullEnded(drag: nil, clamp: free)
        } else {
            place.pullEnded(drag: nil, clamp: free)
            place.reset()
        }
        #expect(place.shift(drag: nil) == .zero)
        // The next pull counts again.
        _ = place.pulled(way, drag: nil, clamp: free)
        #expect(place.shift(drag: nil) == way)
    }

    /// The drag's finger is one of the two: the photo goes as far as the fingers, not twice as far.
    @Test func aPullTakesOverFromTheDrag() {
        var place = PhotoPull()
        let before = CGSize(width: 20, height: 0)
        #expect(place.shift(drag: before) == before)
        _ = place.pulled(.zero, drag: before, clamp: free)
        #expect(place.shift(drag: before) == before)
        _ = place.pulled(way, drag: CGSize(width: 100, height: 10), clamp: free)
        let both = CGSize(width: 100, height: 10)
        #expect(place.shift(drag: both) == both)
        // One finger lifts, the drag's stays down and moves on: the photo stands still until the next drag.
        place.pullEnded(drag: both, clamp: free)
        #expect(place.shift(drag: CGSize(width: 150, height: 10)) == both)
        place.dragEnded(CGSize(width: 150, height: 10), clamp: free)
        place.dragIsOver()
        #expect(place.offset == both)
        place.dragEnded(before, clamp: free)
        #expect(place.offset == CGSize(width: 120, height: 10))
    }

    /// The drag ends before the pull: the next drag counts.
    @Test func aDragAfterThePullCounts() {
        var place = PhotoPull()
        _ = place.pulled(way, drag: .zero, clamp: free)
        place.dragEnded(way, clamp: free)
        place.dragIsOver()
        place.pullEnded(drag: nil, clamp: free)
        #expect(place.offset == way)
        #expect(place.shift(drag: CGSize(width: 1, height: 1)) == CGSize(width: 81, height: 11))
    }

    @Test func anEndWithoutAPullChangesNothing() {
        var place = PhotoPull()
        place.dragEnded(way, clamp: free)
        place.pullEnded(drag: nil, clamp: { _ in .zero })
        #expect(place.offset == way)
    }

    /// The finger that lifts last after a pull is no swipe; the next touch may be one.
    @Test func aPressRemembersThePullUntilTheNextOne() {
        var press = PanelPress()
        press.begin(at: .now, isPulled: false)
        #expect(!press.wasPulled)
        press.pulled()
        press = press.ended(at: .now)
        #expect(press.wasPulled)
        press.begin(at: .now, isPulled: true)
        #expect(press.wasPulled)
        press = press.ended(at: .now)
        press.begin(at: .now, isPulled: false)
        #expect(!press.wasPulled)
    }
}
