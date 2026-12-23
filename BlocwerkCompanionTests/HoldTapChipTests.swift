import CoreGraphics
import Testing
@testable import Blocwerk

/// Where the label of a tapped hold stands on a photo of 326 x 163 points, as on an iPhone SE.
struct HoldTapChipTests {
    private let photo = CGRect(x: 0, y: 0, width: 326, height: 163)
    private let chip = CGSize(width: 140, height: 26)

    private func centre(_ x: CGFloat, _ y: CGFloat, chip: CGSize? = nil, heat: Bool = false) -> CGPoint {
        HoldTapChip.centre(
            of: chip ?? self.chip, hold: CGRect(x: x - 8, y: y - 8, width: 16, height: 16), visible: photo,
            buttons: HoldTapChip.buttons(in: photo, hasLeft: true, hasRight: true, showsHeat: heat))
    }

    @Test func itIsCentredOnTheHoldWhereItFits() {
        #expect(centre(163, 60) == CGPoint(x: 163, y: 29))
        #expect(centre(78, 60) == CGPoint(x: 78, y: 29), "no button at that height")
        #expect(centre(248, 60) == CGPoint(x: 248, y: 29))
    }

    @Test func itStartsAndEndsAtThePhotosEdge() {
        // Near the top there is no room above: it stands below, still over the chevrons.
        #expect(centre(20, 12, chip: CGSize(width: 140, height: 16)) == CGPoint(x: 74, y: 38))
        #expect(centre(306, 12, chip: CGSize(width: 140, height: 16)) == CGPoint(x: 252, y: 38))
        #expect(centre(20, 60).x == 74)
        #expect(centre(306, 60).x == 252)
    }

    @Test func itKeepsClearOfAButtonAtItsOwnHeight() {
        // Beside the chevrons in the middle, and beside the tools in the lower corners.
        #expect(centre(20, 112) == CGPoint(x: 126, y: 81))
        #expect(centre(306, 112) == CGPoint(x: 200, y: 81))
        let low = CGSize(width: 140, height: 60)
        #expect(centre(20, 60, chip: low) == CGPoint(x: 126, y: 108))
        #expect(centre(20, 60, chip: low, heat: true).x > 126, "the heat's tools take more room")
    }

    @Test func theLongestWordsFitBetweenTheButtons() {
        let wide = CGSize(width: HoldTapChip.maxWidth(in: photo), height: 40)
        for x in [20, 163, 306] as [CGFloat] {
            #expect(centre(x, 120, chip: wide).x == 163)
        }
    }

    @Test func withTooLittleRoomOnBothSidesItTakesTheRoomierOne() {
        let tall = CGSize(width: 140, height: 70)
        #expect(centre(163, 72, chip: tall) == CGPoint(x: 163, y: 124))
        #expect(centre(163, 90, chip: tall) == CGPoint(x: 163, y: 39))
    }

    @Test func zoomedInItStaysInThePartThatShowsAndLeavesWithItsHold() {
        let visible = CGRect(x: 100, y: 100, width: 326, height: 163)
        let near = HoldTapChip.centre(of: chip, hold: CGRect(x: 90, y: 180, width: 30, height: 30), visible: visible)
        #expect(near == CGPoint(x: 174, y: 157))
        let gone = HoldTapChip.centre(of: chip, hold: CGRect(x: 0, y: 0, width: 20, height: 20), visible: visible)
        #expect(!visible.contains(gone))
    }
}
