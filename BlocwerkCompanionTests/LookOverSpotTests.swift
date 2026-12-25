import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// What a tap on the panel's photo means, by the instance's own rule.
struct LookOverSpotTests {
    private let portrait = CGSize(width: 900, height: 1200)
    private let asked = UUID()

    /// A square of 100 pixels around the middle of the portrait photo.
    private func square(_ id: UUID = UUID(), side: CGFloat = 100, kept: Bool = false, stackedOn: UUID? = nil) -> LookOverPanelHold {
        let dx = side / 2 / 900, dy = side / 2 / 1200
        let shape = [(-dx, -dy), (dx, -dy), (dx, dy), (-dx, dy)].map { DocumentPoint(dx: $0.0, dy: $0.1) }
        return LookOverPanelHold(id: id, x: 0.5, y: 0.5, radius: 0.04, shapePoints: shape, kept: kept, stackedOn: stackedOn)
    }

    private func tap(
        _ x: CGFloat, _ y: CGFloat, _ holds: [LookOverPanelHold], size: CGSize?, canReassign: Bool = true
    ) -> LookOverTap {
        LookOverSpot.tap(at: CGPoint(x: x, y: y), holds: holds, asked: asked, size: size, canReassign: canReassign)
    }

    /// Pixels of the portrait photo as shares of it.
    private func pixels(_ x: CGFloat, _ y: CGFloat, _ holds: [LookOverPanelHold]) -> LookOverTap {
        tap(x / 900, y / 1200, holds, size: portrait)
    }

    @Test func aSpotInsideAHoldOrAHairBesideItMeansTheHold() {
        let hold = square()
        #expect(pixels(450, 600, [hold]) == .hold(hold.id))
        #expect(pixels(502, 600, [hold]) == .hold(hold.id))
        #expect(pixels(504, 600, [hold]) == .spot)
    }

    @Test func aCircleIsMeasuredByThePhotosLongSide() {
        // Radius 0.04 of 1200 pixels is 48, also across the 900.
        let circle = LookOverPanelHold(x: 0.5, y: 0.5, radius: 0.04)
        #expect(pixels(450 + 50, 600, [circle]) == .hold(circle.id))
        #expect(pixels(450 + 52, 600, [circle]) == .spot)
        #expect(pixels(450, 600 + 52, [circle]) == .spot)
    }

    @Test func ofTwoHoldingTheSpotTheSmallerOneInFrontIsMeant() {
        let large = square(side: 200), small = square(side: 60)
        #expect(pixels(450, 600, [large, small]) == .hold(small.id))
        #expect(pixels(450, 600, [small, large]) == .hold(small.id))
        #expect(pixels(530, 600, [large, small]) == .hold(large.id))
    }

    @Test func aHoldThatSitsOnAnotherIsInFrontOfItHoweverLarge() {
        let base = square(side: 60)
        let upper = square(side: 200, stackedOn: base.id)
        #expect(pixels(450, 600, [base, upper]) == .hold(upper.id))
    }

    @Test func aKeptHoldAndTheAskedOneAreNeverMeant() {
        #expect(pixels(450, 600, [square(kept: true)]) == .spot)
        #expect(pixels(450, 600, [square(asked)]) == .spot)
    }

    @Test func withoutThePhotosSizeOnlyInsideCounts() {
        let hold = square()
        let edge = 0.5 + 50.0 / 900
        #expect(tap(edge - 0.001, 0.5, [hold], size: nil) == .hold(hold.id))
        #expect(tap(edge + 0.001, 0.5, [hold], size: nil) == .spot)
        #expect(tap(edge + 0.001, 0.5, [hold], size: portrait) == .hold(hold.id))
    }

    @Test func aModeratorPicksNoHoldButTheWall() {
        #expect(tap(0.5, 0.5, [square()], size: portrait, canReassign: false) == .blocked)
        #expect(tap(0.1, 0.1, [square()], size: portrait, canReassign: false) == .spot)
    }

    @Test func outsideThePhotoIsNothing() {
        #expect(tap(1.01, 0.5, [], size: portrait) == .outside)
        #expect(tap(0.5, -0.01, [], size: portrait) == .outside)
    }
}
