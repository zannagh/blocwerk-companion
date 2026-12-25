import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The stage's maths: photo to screen and back, zoom, clamping, flying to a hold and what a finger means.
struct HoldStageTests {
    /// A square photo in a tall stage: it fits the width, 400 points, 200 below the top.
    private let whole = StageViewport(photo: CGSize(width: 1000, height: 1000), view: CGSize(width: 400, height: 800))

    @Test func theWholePhotoIsCentredAndTheEditorOpensFillingTheHeight() {
        #expect(whole.frame == CGRect(x: 0, y: 200, width: 400, height: 400))
        let opened = StageViewport.opening(photo: whole.photo, view: whole.view)
        #expect(opened.frame == CGRect(x: -200, y: 0, width: 800, height: 800))
    }

    @Test func screenAndPhotoPointsGoThereAndBack() {
        let spot = CGPoint(x: 0.25, y: 0.75)
        #expect(whole.screen(spot) == CGPoint(x: 100, y: 500))
        #expect(whole.normalized(whole.screen(spot)) == spot)
    }

    @Test func zoomKeepsTheSpotUnderTheFingerAndStopsAtTwelveTimes() {
        var viewport = StageViewport.opening(photo: whole.photo, view: whole.view)
        let anchor = CGPoint(x: 100, y: 300)
        let spot = viewport.normalized(anchor)
        viewport.zoom(to: 4, about: anchor)
        #expect(abs(viewport.screen(spot).x - anchor.x) < 0.001)
        #expect(abs(viewport.screen(spot).y - anchor.y) < 0.001)
        viewport.zoom(to: 30, about: anchor)
        #expect(viewport.zoom == 12)
        viewport.zoom(to: 0.1, about: anchor)
        #expect(viewport.zoom == 1)
    }

    @Test(arguments: [CGFloat(1), 2, 12])
    func eachEdgeOfThePhotoCanBeBroughtToTheMiddle(zoom: CGFloat) {
        var viewport = whole
        viewport.zoom(to: zoom, about: CGPoint(x: 200, y: 400))
        viewport.pan(by: CGPoint(x: 10_000, y: 10_000))
        #expect(viewport.screen(.zero) == CGPoint(x: 200, y: 400))
        viewport.pan(by: CGPoint(x: -20_000, y: -20_000))
        #expect(viewport.screen(CGPoint(x: 1, y: 1)) == CGPoint(x: 200, y: 400))
    }

    @Test func behindACardTheBottomEdgeComesUpToTheMiddleOfWhatIsInSight() {
        var viewport = whole
        viewport.obscuredBottom = 500
        viewport.pan(by: CGPoint(x: 0, y: -10_000))
        #expect(viewport.frame.maxY == 150)
        let last = CGRect(x: 0.4, y: 0.97, width: 0.02, height: 0.02)
        let there = viewport.flying(to: last)
        #expect(abs(there.screen(CGPoint(x: last.midX, y: last.midY)).y - 150) < 0.001)
    }

    @Test func theCardGoneThePhotoFillsTheStageAgain() {
        var viewport = StageViewport.opening(photo: whole.photo, view: whole.view)
        viewport.obscuredBottom = 300
        viewport.pan(by: CGPoint(x: 0, y: -10_000))
        #expect(viewport.frame.maxY == 250)
        viewport.obscuredBottom = 0
        #expect(viewport.covering().frame.maxY == 800)
        // The whole photo, smaller than the stage, comes back to its middle; one that covers it stays.
        var small = whole
        small.pan(by: CGPoint(x: 0, y: -150))
        #expect(small.covering().frame == whole.frame)
        let opened = StageViewport.opening(photo: whole.photo, view: whole.view)
        #expect(opened.covering() == opened)
    }

    @Test func aStageOfAnotherHeightLeavesThePhotoWhereItIs() {
        for photo in [CGSize(width: 1000, height: 1000), CGSize(width: 500, height: 2000)] {
            var viewport = StageViewport(photo: photo, view: whole.view)
            viewport.zoom(to: 2, about: CGPoint(x: 200, y: 400))
            let before = viewport.frame
            viewport.resize(to: CGSize(width: 400, height: 744))
            #expect(abs(viewport.frame.minY - before.minY) < 0.001 && abs(viewport.frame.width - before.width) < 0.001)
            #expect(abs(viewport.frame.minX - before.minX) < 0.001)
        }
    }

    @Test func aSmallHoldComesCloserAndIntoSight() {
        let box = CGRect(x: 0.9, y: 0.9, width: 0.02, height: 0.02)
        #expect(whole.needsFlight(to: box))
        let there = whole.flying(to: box)
        #expect(!there.needsFlight(to: box))
        #expect(there.zoom > whole.zoom)
        #expect(!there.needsFlight(to: CGRect(x: 0.85, y: 0.85, width: 0.2, height: 0.2)))
        #expect(whole.interpolated(to: there, at: 1) == there)
    }

    /// The highlight's bar lies over the top of the stage: a hold under it is not in sight.
    @Test func aHoldUnderTheBarComesOutBelowIt() {
        var viewport = StageViewport.opening(photo: whole.photo, view: whole.view)
        let box = CGRect(x: 0.45, y: 0.05, width: 0.1, height: 0.05)
        #expect(!viewport.needsFlight(to: box))
        viewport.obscuredTop = 116
        #expect(viewport.needsFlight(to: box))
        viewport.obscuredBottom = 400
        let there = viewport.flying(to: box)
        #expect(!there.needsFlight(to: box))
        #expect(abs(there.screen(CGPoint(x: box.midX, y: box.midY)).y - 258) < 0.001)
    }

    /// The hold runs straight to its place while the photo comes closer; it never leaves the stage on the way.
    @Test func onTheWayToAHoldItStaysOnAStraightLine() {
        let start = StageViewport.opening(photo: whole.photo, view: whole.view)
        let box = CGRect(x: 0.895, y: 0.495, width: 0.01, height: 0.01)
        let target = start.flying(to: box)
        let spot = CGPoint(x: box.midX, y: box.midY)
        let from = start.screen(spot).x, to = target.screen(spot).x
        #expect(target.zoom > start.zoom * 2 && from > to)
        var last = from
        for step in 1...10 {
            let x = start.interpolated(to: target, at: CGFloat(step) / 10).screen(spot).x
            #expect(x < last + 0.001 && x > to - 0.001)
            last = x
        }
        #expect(abs(last - to) < 0.001)
    }

    @Test func aDrawnLayerIsTransformedToWhereThePhotoNowIs() {
        var now = StageViewport.opening(photo: whole.photo, view: whole.view)
        let drawn = now
        now.zoom(to: 3, about: CGPoint(x: 50, y: 70))
        let transform = now.transform(from: drawn)
        let middle = CGPoint(x: 200, y: 400)
        let spot = CGPoint(x: 0.3, y: 0.6)
        let was = drawn.screen(spot)
        let moved = CGPoint(x: was.x - middle.x, y: was.y - middle.y).applying(transform)
        #expect(abs(moved.x + middle.x - now.screen(spot).x) < 0.001)
        #expect(abs(moved.y + middle.y - now.screen(spot).y) < 0.001)
    }

    @Test func aTapMeansTheSmallestHoldUnderItElseTheNearestWithinReach() {
        let big = EditedHold(x: 0.5, y: 0.5, radius: 0.2)
        let small = EditedHold(x: 0.55, y: 0.5, radius: 0.03)
        let hit = { (x: CGFloat, y: CGFloat) in
            HoldHitTest.hold(at: CGPoint(x: x, y: y), in: [big, small], viewport: whole)?.id
        }
        #expect(hit(220, 400) == small.id)
        #expect(hit(140, 400) == big.id)
        // 15 points left of the big hold's edge, then 30.
        #expect(hit(105, 400) == big.id)
        #expect(hit(90, 400) == nil)
    }
}
