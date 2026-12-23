import CoreGraphics
import SwiftUI
import Testing
@testable import Blocwerk

struct LensPlacementTests {
    /// In the middle, at every edge, in the corners and dragged outside: always straight above, never moved aside.
    @Test(arguments: [
        CGPoint(x: 180, y: 300), CGPoint(x: 0, y: 0), CGPoint(x: 360, y: 10), CGPoint(x: 5, y: 160), CGPoint(x: 355, y: 480),
        CGPoint(x: -200, y: 240), CGPoint(x: 180, y: -300),
    ])
    func straightAboveTheFinger(finger: CGPoint) throws {
        let lens = try #require(LensPlacement.place(finger: finger, size: 140))
        #expect(lens.center.x == finger.x)
        #expect(lens.center.y + 70 == finger.y - LensPlacement.gap)
        #expect(lens.diameter == 140)
    }

    /// The gap is measured from the brush's edge, so a bigger brush never comes near the lens.
    @Test(arguments: [0, 6, 44, 69] as [CGFloat])
    func theGapStartsAtTheBrushsEdge(radius: CGFloat) throws {
        let lens = try #require(LensPlacement.place(finger: CGPoint(x: 100, y: 400), reach: radius, size: 140))
        #expect(400 - radius - (lens.center.y + 70) == LensPlacement.gap)
    }

    @Test func aBrushAsWideAsTheLensNeedsNone() {
        #expect(LensPlacement.place(finger: .zero, reach: 70, size: 140) == nil)
        #expect(LensPlacement.place(finger: .zero, reach: 200, size: 140) == nil)
    }

    /// Pulled as far as it goes, the photo's edge is in the middle of the frame, zoomed in or not.
    @MainActor
    @Test(arguments: [1, 3] as [CGFloat])
    func everyEdgeCanBePulledToTheMiddle(zoom: CGFloat) {
        let base = CGSize(width: 360, height: 240), size = CGSize(width: 360 * zoom, height: 240 * zoom)
        let far = ZoomableArea<EmptyView>.clamped(CGSize(width: 9_999, height: 9_999), base: base, size: size, pulls: true)
        let start = ZoomViewport.of(base: base, size: size, offset: far).visible
        #expect(abs(start.minX * size.width + 180) < 0.001 && abs(start.minY * size.height + 120) < 0.001)
        let back = ZoomableArea<EmptyView>.clamped(CGSize(width: -9_999, height: -9_999), base: base, size: size, pulls: true)
        let end = ZoomViewport.of(base: base, size: size, offset: back).visible
        #expect(abs((end.maxX - 1) * size.width - 180) < 0.001 && abs((end.maxY - 1) * size.height - 120) < 0.001)
        // Where nothing asks for it, the photo still covers its frame.
        let covers = ZoomableArea<EmptyView>.clamped(CGSize(width: 9_999, height: 9_999), base: base, size: size)
        #expect(covers == CGSize(width: 180 * (zoom - 1), height: 120 * (zoom - 1)))
    }
}
