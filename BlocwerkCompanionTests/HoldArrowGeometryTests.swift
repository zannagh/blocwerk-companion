import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// Where the pull arrow and the squeeze axis are drawn, for given photo fractions and photo sizes.
struct HoldArrowGeometryTests {
    private static func close(_ a: CGPoint, _ b: CGPoint, within: CGFloat = 0.01) -> Bool {
        abs(a.x - b.x) <= within && abs(a.y - b.y) <= within
    }

    @Test func aDownwardPullStartsJustBelowTheHoldOnAWidePhoto() throws {
        let arrow = try #require(HoldArrowGeometry.pull(
            x: 0.5, y: 0.5, radius: 0.02, pull: DocumentPoint(dx: 0, dy: 0.1), size: CGSize(width: 1000, height: 500)))
        #expect(Self.close(arrow.start, CGPoint(x: 500, y: 260.5)))
        #expect(Self.close(arrow.tip, CGPoint(x: 500, y: 276.5)))
        // The head: 38 % of the 16 pt shaft back from the tip, 70 % of that to each side.
        #expect(Self.close(arrow.left, CGPoint(x: 495.744, y: 270.42)))
        #expect(Self.close(arrow.right, CGPoint(x: 504.256, y: 270.42)))
    }

    @Test(arguments: [CGSize(width: 2000, height: 1000), CGSize(width: 600, height: 900)])
    func aDiagonalPullLiesOnItsVectorScaledByThePhoto(size: CGSize) throws {
        let pull = DocumentPoint(dx: 0.1, dy: 0.1)
        let arrow = try #require(HoldArrowGeometry.pull(x: 0.5, y: 0.5, radius: 0.02, pull: pull, size: size))
        let along = CGPoint(x: arrow.tip.x - arrow.start.x, y: arrow.tip.y - arrow.start.y)
        let drawn = CGPoint(x: pull.dx * size.width, y: pull.dy * size.height)
        #expect(abs(along.x * drawn.y - along.y * drawn.x) < 1e-6 * size.width * size.height, "parallel")
        #expect(along.x > 0 && along.y > 0, "same way")
        // The start lies on the hold's outline (an ellipse on the photo) widened by 5 %.
        let ex = (arrow.start.x - 0.5 * size.width) / (0.02 * size.width)
        let ey = (arrow.start.y - 0.5 * size.height) / (0.02 * size.height)
        #expect(abs((ex * ex + ey * ey).squareRoot() - 1.05) < 1e-9)
    }

    @Test func aSqueezeAxisIsTwoArrowsPointingInAtTheHold() throws {
        let pair = try #require(HoldArrowGeometry.squeeze(
            x: 0.5, y: 0.5, radius: 0.02, axis: DocumentPoint(dx: 0.04, dy: 0), size: CGSize(width: 1000, height: 500)))
        #expect(Self.close(pair.first.start, CGPoint(x: 457, y: 250)))
        #expect(Self.close(pair.first.tip, CGPoint(x: 479, y: 250)))
        #expect(Self.close(pair.second.start, CGPoint(x: 543, y: 250)))
        #expect(Self.close(pair.second.tip, CGPoint(x: 521, y: 250)))
    }

    @Test func aVerticalSqueezeOnATallPhotoUsesItsHeight() throws {
        let pair = try #require(HoldArrowGeometry.squeeze(
            x: 0.25, y: 0.5, radius: 0.01, axis: DocumentPoint(dx: 0, dy: 0.02), size: CGSize(width: 400, height: 800)))
        // near 0.0105, far 0.0105 + max(0.011, 0.021) = 0.0315 of the height.
        #expect(Self.close(pair.first.start, CGPoint(x: 100, y: 374.8)))
        #expect(Self.close(pair.first.tip, CGPoint(x: 100, y: 391.6)))
        #expect(Self.close(pair.second.tip, CGPoint(x: 100, y: 408.4)))
    }

    @Test func noDirectionDrawsNothing() {
        let size = CGSize(width: 100, height: 100)
        #expect(HoldArrowGeometry.pull(x: 0.5, y: 0.5, radius: 0.02, pull: DocumentPoint(dx: 0, dy: 0), size: size) == nil)
        #expect(HoldArrowGeometry.squeeze(x: 0.5, y: 0.5, radius: 0.02, axis: DocumentPoint(dx: 0, dy: 0), size: size) == nil)
        #expect(HoldArrowGeometry.pull(x: 0.5, y: 0.5, radius: 0.02, pull: DocumentPoint(dx: 0, dy: 1), size: .zero) == nil)
    }

    @Test func aHoldWithoutThemHasNeither() throws {
        let json = """
        { "id": "7a000000-0000-4000-8000-000000000001", "panelId": null, "generation": 1, "x": 0.5, "y": 0.5,
          "radius": 0.02, "color": null, "category": "Hand", "handType": null, "onKickboard": false, "virtual": false,
          "kept": false, "stackedOn": null, "shape": null, "control": null, "holes": null }
        """
        let hold = try DocumentDecoder.decode(HoldsDocumentHold.self, from: Data(json.utf8))
        #expect(HoldArrowGeometry.pull(of: hold, size: CGSize(width: 100, height: 100)) == nil)
        #expect(HoldArrowGeometry.squeeze(of: hold, size: CGSize(width: 100, height: 100)) == nil)
    }
}
