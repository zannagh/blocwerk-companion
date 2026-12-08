import CoreGraphics
import Testing
@testable import Blocwerk

struct LensPlacementTests {
    private let view = CGRect(x: 0, y: 0, width: 360, height: 480)

    @Test func aboveTheFingerWhereThereIsRoom() throws {
        let lens = try #require(LensPlacement.place(finger: CGPoint(x: 180, y: 300), in: view, size: 140))
        #expect(lens == LensPlacement(center: CGPoint(x: 180, y: 206), diameter: 140))
        try expectSound(lens, finger: CGPoint(x: 180, y: 300), in: view)
    }

    @Test func nearTheTopItGoesToTheSideWithMoreRoomNeverBelow() throws {
        let leftHalf = try #require(LensPlacement.place(finger: CGPoint(x: 100, y: 20), in: view, size: 140))
        #expect(leftHalf.center.x > 100 && leftHalf.diameter == 140)
        let rightHalf = try #require(LensPlacement.place(finger: CGPoint(x: 260, y: 20), in: view, size: 140))
        #expect(rightHalf.center.x < 260 && rightHalf.diameter == 140)
        for lens in [leftHalf, rightHalf] {
            // Level with the top, not under the finger's row.
            #expect(lens.center.y == 74)
        }
        try expectSound(leftHalf, finger: CGPoint(x: 100, y: 20), in: view)
        try expectSound(rightHalf, finger: CGPoint(x: 260, y: 20), in: view)
    }

    @Test func everyCornerAndEdgeKeepsItInsideAndOffTheFinger() throws {
        let fingers = [
            CGPoint(x: 0, y: 0), CGPoint(x: 360, y: 0), CGPoint(x: 0, y: 480), CGPoint(x: 360, y: 480),
            CGPoint(x: 180, y: 0), CGPoint(x: 0, y: 240), CGPoint(x: 360, y: 240), CGPoint(x: 180, y: 480),
            CGPoint(x: 5, y: 160), CGPoint(x: 355, y: 167), CGPoint(x: 180, y: 167),
        ]
        for finger in fingers {
            let lens = try #require(LensPlacement.place(finger: finger, in: view, size: 140), "\(finger)")
            try expectSound(lens, finger: finger, in: view)
        }
    }

    @Test func aViewOffTheOriginIsMetToo() throws {
        let shown = CGRect(x: 40, y: -120, width: 300, height: 260)
        for finger in [CGPoint(x: 40, y: -120), CGPoint(x: 340, y: 140), CGPoint(x: 190, y: -100), CGPoint(x: 190, y: 10)] {
            let lens = try #require(LensPlacement.place(finger: finger, in: shown, size: 140), "\(finger)")
            try expectSound(lens, finger: finger, in: shown)
        }
    }

    @Test func aShortViewGetsASmallerLensBeside() throws {
        // 100 pt tall: no 140 pt lens fits anywhere; the side has room for one as tall as the view.
        let strip = CGRect(x: 0, y: 0, width: 360, height: 100)
        let lens = try #require(LensPlacement.place(finger: CGPoint(x: 60, y: 50), in: strip, size: 140))
        #expect(lens.diameter == 92)
        #expect(lens.center.x > 60)
        try expectSound(lens, finger: CGPoint(x: 60, y: 50), in: strip)
    }

    @Test func aViewTooSmallShowsNoLens() {
        #expect(LensPlacement.place(finger: CGPoint(x: 20, y: 20), in: CGRect(x: 0, y: 0, width: 50, height: 300), size: 140) == nil)
        #expect(LensPlacement.place(finger: CGPoint(x: 20, y: 20), in: .zero, size: 140) == nil)
        // Room for a lens, but none of it clear of the finger: nothing rather than under it.
        #expect(LensPlacement.place(finger: CGPoint(x: 40, y: 40), in: CGRect(x: 0, y: 0, width: 80, height: 80), size: 140) == nil)
    }

    @Test func aFingerDraggedOutOfTheViewKeepsTheLensInside() throws {
        for finger in [CGPoint(x: 180, y: 900), CGPoint(x: -200, y: 240), CGPoint(x: 700, y: 240), CGPoint(x: 180, y: -300)] {
            let lens = try #require(LensPlacement.place(finger: finger, in: view, size: 140), "\(finger)")
            try expectSound(lens, finger: finger, in: view)
        }
    }

    /// Wholly inside the view (with its margin), at least `gap` clear of the finger, and never lower than it.
    private func expectSound(_ lens: LensPlacement, finger: CGPoint, in area: CGRect) throws {
        let half = lens.diameter / 2
        let inner = area.insetBy(dx: LensPlacement.margin, dy: LensPlacement.margin)
        #expect(lens.center.x - half >= inner.minX - 0.001 && lens.center.x + half <= inner.maxX + 0.001, "\(lens) in \(area)")
        #expect(lens.center.y - half >= inner.minY - 0.001 && lens.center.y + half <= inner.maxY + 0.001, "\(lens) in \(area)")
        let distance = hypot(lens.center.x - finger.x, lens.center.y - finger.y)
        #expect(distance >= half + LensPlacement.gap - 0.001, "\(lens) over \(finger)")
        #expect(lens.center.y <= max(finger.y, inner.minY + half) + 0.001, "\(lens) below \(finger)")
    }
}
