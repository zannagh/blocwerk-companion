import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

struct OutlinePointsTests {
    /// A square photo of 1000 points on the screen, so 0.1 of it are 100 points.
    private let photo = CGSize(width: 1000, height: 1000)

    private func hold(_ corners: [(Double, Double)]) -> EditedHold {
        var hold = EditedHold(x: 0.5, y: 0.5)
        hold.outline = HoldShape(corners: corners.map { DocumentPoint(dx: $0.0, dy: $0.1) })
        return hold
    }

    private var square: EditedHold {
        hold([(-0.1, -0.1), (0.1, -0.1), (0.1, 0.1), (-0.1, 0.1)])
    }

    /// The square with an unseen corner 10 points beside its second one.
    private var withUnseen: EditedHold {
        hold([(-0.1, -0.1), (0.1, -0.1), (0.1, -0.09), (0.1, 0.1), (-0.1, 0.1)])
    }

    @Test func pointsTooCloseForAFingerShareAHandle_ThePickedOneAlwaysHasOne() {
        let points = OutlinePoints(withUnseen)
        #expect(points.handles(on: photo, picked: nil) == [0, 1, 3, 4])
        #expect(points.handles(on: photo, picked: 2) == [0, 2, 3, 4])
        // Ten times closer there is room for all.
        #expect(points.handles(on: CGSize(width: 10_000, height: 10_000), picked: nil) == [0, 1, 2, 3, 4])
        // So far away that fewer than three fit: all of them rather than none.
        #expect(points.handles(on: CGSize(width: 100, height: 100), picked: nil) == [0, 1, 2, 3, 4])
        #expect(points.handles(on: photo, picked: 99) == [0, 1, 3, 4])
    }

    @Test func anUnseenPointGoesAlongWithItsNeighbour_ThoseWithAHandleStay() {
        let points = OutlinePoints(withUnseen)
        let moved = points.moving(1, to: CGPoint(x: 0.7, y: 0.4), handles: [0, 1, 3, 4])
        #expect(abs(moved.points[1].dx - 0.2) < 1e-12)
        // One step of two on the way to the next handle: half the way.
        #expect(abs(moved.points[2].dx - 0.15) < 1e-12)
        #expect([0, 3, 4].allSatisfy { moved.points[$0] == points.points[$0] })
    }

    @Test func aPointStaysOnThePhoto() {
        let moved = OutlinePoints(square).moving(0, to: CGPoint(x: -3, y: 0.4), handles: [0, 1, 2, 3])
        #expect(moved.spot(0) == CGPoint(x: 0, y: 0.4))
    }

    @Test func removingTakesTheUnseenOnesBesideIt_ThreeStay() {
        let points = OutlinePoints(withUnseen)
        #expect(points.removing(1, handles: [0, 1, 3, 4])?.points == [points.points[3], points.points[4], points.points[0]])
        #expect(OutlinePoints(square).removing(0, handles: [0, 1, 2]) == nil)
    }

    @Test func aTapOnTheLineAddsAPointThere() throws {
        let points = OutlinePoints(square)
        let added = try #require(points.adding(near: CGPoint(x: 0.55, y: 0.39), on: photo, reach: 16))
        #expect(added.index == 1 && added.points.points.count == 5)
        #expect(abs(added.points.points[1].dx - 0.05) < 1e-12 && abs(added.points.points[1].dy + 0.1) < 1e-12)
        // The last edge runs back to the first point.
        #expect(points.adding(near: CGPoint(x: 0.4, y: 0.5), on: photo, reach: 16)?.index == 4)
        #expect(points.adding(near: CGPoint(x: 0.5, y: 0.5), on: photo, reach: 16) == nil)
    }

    @Test func onACurveTheNewPointGoesBetweenTheRightTwo() throws {
        var hold = square
        hold.outline = hold.outline.smoothed
        let points = OutlinePoints(hold)
        #expect(points.isSmooth && points.points.count == 4)
        let line = try #require(hold.shapePoints)
        // The curve has 12 pieces for each of its points; the middle of the third's.
        let on = line[2 * 12 + 6]
        let added = try #require(points.adding(near: CGPoint(x: 0.5 + on.dx, y: 0.5 + on.dy), on: photo, reach: 1))
        #expect(added.index == 3)
        #expect(added.points.points[2] == points.points[2] && added.points.points[4] == points.points[3])
    }

    @Test func aCircleStartsAsItIsDrawn() {
        let hand = OutlinePoints(EditedHold(x: 0.5, y: 0.5, radius: 0.02))
        #expect(hand.points.count == 20 && hand.points.allSatisfy { abs(hypot($0.dx, $0.dy) - 0.02) < 1e-12 })
        let foot = OutlinePoints(EditedHold(x: 0.5, y: 0.5, radius: 0.02, category: "Foot"))
        #expect(foot.points.count == 8 && foot.points.contains(DocumentPoint(dx: 0.02, dy: 0.02)))
    }

    @Test func pointsTheOutlineIsNoLongerTheCurveOfAreLeftOut() {
        let control = [(-0.1, -0.1), (0.1, -0.1), (0.1, 0.1), (-0.1, 0.1)].map { DocumentPoint(dx: $0.0, dy: $0.1) }
        let curve = OutlineSpline.densify(control)
        #expect(HoldShape(read: curve, control: control).control == control)
        #expect(HoldShape(read: Array(curve.dropLast()), control: control).control == nil)
        #expect(HoldShape(read: nil, control: control) == .circle)
        #expect(HoldShape(through: control).cornered == HoldShape(corners: control))
    }
}
