import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// What is said and drawn about a tapped hold, and which presses are taps.
struct HoldTapPickTests {
    @Test func theWordsAreTheWebs() {
        let blue = HoldTapSupport.hold(0.5, 0.5, color: "blue"), plain = HoldTapSupport.hold(0.5, 0.5)
        #expect(HoldTapPick.words(color: nil, boulders: 0, base: nil, above: 0, overlapping: 0) == "not used by a boulder")
        #expect(HoldTapPick.words(color: "yellow", boulders: 1, base: blue, above: 1, overlapping: 0)
            == "Yellow · used by 1 boulder · on the blue hold · 1 hold on it")
        #expect(HoldTapPick.words(color: "#123456", boulders: 3, base: plain, above: 2, overlapping: 1)
            == "used by 3 boulders · on another hold · 2 holds on it · 1 overlapping")
    }

    @Test func theColourIsThePaintsItsOwnOrTheAccent() {
        #expect(HoldTapPick.hex("Yellow") == 0xE6C800)
        #expect(HoldTapPick.hex("#123456") == 0x123456)
        #expect(HoldTapPick.hex(nil) == HoldPalette.unknown.hex)
        #expect(HoldTapPick.hex("mauve") == HoldPalette.unknown.hex)
    }

    @Test func aPickKnowsItsStackItsOverlapAndItsBoulders() {
        let volume = HoldTapSupport.hold(0.5, 0.5, radius: 0.2, color: "blue")
        let hold = HoldTapSupport.hold(0.5, 0.5, radius: 0.1, color: "red", on: volume.id)
        let screw = HoldTapSupport.hold(0.5, 0.5, radius: 0.02, on: hold.id)
        let beside = HoldTapSupport.hold(0.55, 0.5, radius: 0.1)
        let pick = HoldTapPick(hold, of: HoldTap([volume, hold, screw, beside]), counts: [hold.id: 2])
        #expect(pick.base?.id == volume.id)
        #expect(pick.over.map(\.id) == [beside.id, screw.id])
        #expect(pick.words == "Red · used by 2 boulders · on the blue hold · 1 hold on it · 1 overlapping")
    }

    @Test func onlyAShortStillPressWithoutTheLensIsATap() {
        let start = Date(timeIntervalSince1970: 1000)
        func press(moved: CGFloat = 0, lens: Bool = false) -> PanelPress {
            var press = PanelPress(content: CGRect(x: 0, y: 0, width: 100, height: 100))
            press.armedAt = start
            press.track(CGPoint(x: 50 + moved, y: 50), from: CGPoint(x: 50, y: 50))
            if lens {
                press.arm(start)
            }
            return press
        }
        let soon = start.addingTimeInterval(0.2)
        #expect(press().isTap(at: soon))
        #expect(!press().isTap(at: start.addingTimeInterval(0.6)))
        #expect(!press(moved: 9).isTap(at: soon))
        #expect(!press(lens: true).isTap(at: soon))
        // The tap is told only once no second one followed: the press has ended by then.
        #expect(press().ended(at: soon).isTap(at: start.addingTimeInterval(5)))
        #expect(!press(lens: true).ended(at: soon).isTap(at: soon))
    }
}
