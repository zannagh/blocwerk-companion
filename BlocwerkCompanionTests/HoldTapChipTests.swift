import CoreGraphics
import Testing
@testable import Blocwerk

/// Where the label of a tapped hold stands on a photo of 326 x 163 points, as on an iPhone SE.
struct HoldTapChipTests {
    private let photo = CGRect(x: 0, y: 0, width: 326, height: 163)
    private let chip = CGSize(width: 140, height: 26)
    private let sides = HoldTapButtons(left: true, right: true)
    private let notice = CGSize(width: 210, height: 24)

    private func hold(_ x: CGFloat, _ y: CGFloat) -> CGRect {
        CGRect(x: x - 8, y: y - 8, width: 16, height: 16)
    }

    private func centre(_ x: CGFloat, _ y: CGFloat, chip: CGSize? = nil, _ buttons: HoldTapButtons? = nil) -> CGPoint {
        HoldTapChip.centre(
            of: chip ?? self.chip, hold: hold(x, y), visible: photo,
            buttons: (buttons ?? sides).frames(in: photo, notice: notice))
    }

    @Test func itIsCentredOnTheHoldWhereItFits() {
        #expect(centre(163, 60) == CGPoint(x: 163, y: 29))
        #expect(centre(78, 60) == CGPoint(x: 78, y: 29), "no button at that height")
        #expect(centre(248, 60) == CGPoint(x: 248, y: 29))
    }

    @Test func itStartsAndEndsAtThePhotosEdge() {
        #expect(centre(20, 60) == CGPoint(x: 74, y: 29))
        #expect(centre(306, 60) == CGPoint(x: 252, y: 29))
        // No room above: below the hold, still over the chevrons.
        let flat = CGSize(width: 140, height: 16)
        #expect(centre(20, 12, chip: flat) == CGPoint(x: 74, y: 38))
        #expect(centre(306, 12, chip: flat) == CGPoint(x: 252, y: 38))
    }

    @Test func aChevronAboveMovesIt() {
        // Where it would stand is the chevron to the panel above: it goes below the hold.
        #expect(centre(163, 60, HoldTapButtons(up: true, down: true)) == CGPoint(x: 163, y: 91))
    }

    @Test func theOutdatedNoticeMovesIt() {
        #expect(centre(78, 60, HoldTapButtons(isOutdated: true)) == CGPoint(x: 78, y: 91))
    }

    @Test func thePencilMovesIt() {
        #expect(centre(306, 60, HoldTapButtons()) == CGPoint(x: 252, y: 29))
        #expect(centre(306, 60, HoldTapButtons(offersEdit: true)) == CGPoint(x: 252, y: 91))
    }

    @Test func onAFlatPhotoThePencilStandsBesideTheChevron() {
        let pencil = HoldTapButtons(right: true, offersEdit: true)
        let flat = pencil.frames(in: CGRect(x: 0, y: 0, width: 326, height: 130), notice: notice)
        #expect(flat.contains(CGRect(x: 222, y: 8, width: 44, height: 44)))
        #expect(flat.contains(CGRect(x: 274, y: 43, width: 44, height: 44)), "the chevron")
        #expect(pencil.frames(in: photo, notice: notice).contains(CGRect(x: 274, y: 8, width: 44, height: 44)))
        let alone = HoldTapButtons(offersEdit: true).frames(in: CGRect(x: 0, y: 0, width: 326, height: 130), notice: notice)
        #expect(alone.contains(CGRect(x: 274, y: 8, width: 44, height: 44)))
    }

    @Test func aWideNoticeLeavesThePencilItsRoom() {
        let wide = CGSize(width: 500, height: 40)
        let frames = HoldTapButtons(isOutdated: true, offersEdit: true).frames(in: photo, notice: wide)
        #expect(frames.contains(CGRect(x: 8, y: 8, width: 258, height: 40)))
    }

    @Test(arguments: [
        HoldTapButtons(), HoldTapButtons(left: true, right: true), HoldTapButtons(left: true, right: true, up: true, down: true),
        HoldTapButtons(right: true, isOutdated: true), HoldTapButtons(right: true, showsHeat: true),
        HoldTapButtons(left: true, right: true, offersEdit: true), HoldTapButtons(right: true, isOutdated: true, offersEdit: true),
    ])
    func itIsInViewAndClearOfTheHoldAndEveryButtonWhereverTheHoldIs(buttons: HoldTapButtons) {
        let frames = buttons.frames(in: photo, notice: notice)
        for column in 0..<19 {
            for row in 0..<12 {
                let x = CGFloat(10 + 17 * column), y = CGFloat(10 + 13 * row)
                let at = centre(x, y, chip: CGSize(width: 120, height: 26), buttons)
                let label = CGRect(x: at.x - 60, y: at.y - 13, width: 120, height: 26)
                #expect(photo.contains(label) && !label.intersects(hold(x, y)), "hold at \(x), \(y)")
                #expect(!frames.contains { $0.intersects(label) }, "hold at \(x), \(y)")
            }
        }
    }

    @Test func theLongestWordsFindAPlaceBesideTheChevrons() {
        let wide = CGSize(width: HoldTapChip.maxWidth(in: photo), height: 40)
        for x in [20, 163, 306] as [CGFloat] {
            let at = centre(x, 120, chip: wide)
            let label = CGRect(x: at.x - wide.width / 2, y: at.y - 20, width: wide.width, height: 40)
            #expect(photo.contains(label) && !sides.frames(in: photo, notice: notice).contains { $0.intersects(label) })
        }
    }

    @Test func whereNoPlaceIsFreeTheButtonsCoverAsLittleAsCanBe() {
        let all = HoldTapButtons(left: true, right: true, up: true, down: true, isOutdated: true)
        let wide = CGSize(width: HoldTapChip.maxWidth(in: photo), height: 42)
        let at = centre(160, 75, chip: wide, all)
        let label = CGRect(x: at.x - wide.width / 2, y: at.y - 21, width: wide.width, height: 42)
        let covered = all.frames(in: photo, notice: notice).map { $0.intersection(label) }.filter { !$0.isNull }
            .reduce(0) { $0 + $1.width * $1.height }
        #expect(photo.contains(label) && !label.intersects(hold(160, 75)))
        #expect(covered < 0.2 * label.width * label.height)
    }

    @Test func withTooLittleRoomItTakesTheRoomierSide() {
        let tall = CGSize(width: 140, height: 70)
        #expect(centre(163, 72, chip: tall) == CGPoint(x: 163, y: 124))
        #expect(centre(163, 90, chip: tall) == CGPoint(x: 163, y: 39))
        let filling = HoldTapChip.centre(of: tall, hold: CGRect(x: -50, y: 20, width: 430, height: 200), visible: photo)
        #expect(filling == CGPoint(x: 165, y: 39))
    }

    @Test func zoomedInItStaysInThePartThatShowsAndLeavesWithItsHold() {
        let visible = CGRect(x: 100, y: 100, width: 326, height: 163)
        let near = HoldTapChip.centre(of: chip, hold: CGRect(x: 90, y: 180, width: 30, height: 30), visible: visible)
        #expect(near == CGPoint(x: 174, y: 157))
        let gone = HoldTapChip.centre(of: chip, hold: CGRect(x: 0, y: 0, width: 20, height: 20), visible: visible)
        #expect(!visible.contains(gone))
    }
}
