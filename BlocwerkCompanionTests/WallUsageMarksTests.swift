import Foundation
import Testing
@testable import Blocwerk

/// The wall view's usage colours: the step of a count, which mark a hold gets at which size, and the legend.
struct WallUsageMarksTests {
    /// Round holds on a square photo of 1000 points: `side` is the hold's side on screen.
    private static let size = CGSize(width: 1000, height: 1000)

    private static func hold(_ side: CGFloat, at x: Double = 0.5) -> HoldsDocumentHold {
        HoldTapSupport.hold(x, 0.5, radius: Double(side) / 2000)
    }

    private static func parts(_ side: CGFloat, count: Int) -> (marked: [HoldHighlightMark], dots: [HoldHighlightMark]) {
        let one = hold(side)
        return WallUsageMarks.parts(
            WallUsageMarks.unit([one], counts: [one.id: count]), size: size, seen: CGRect(origin: .zero, size: size))
    }

    @Test(arguments: [(0, "u0"), (1, "u1"), (2, "u2"), (3, "u2"), (4, "u4"), (5, "u4"), (6, "u6"), (40, "u6")])
    func theStepOfACount(count: Int, key: String) {
        #expect(UsageStep.of(count).key == key)
    }

    @Test func aUsedHoldIsADotUnder14AndPaintedFromThere() {
        let small = Self.parts(13.9, count: 2), large = Self.parts(14.01, count: 2)
        #expect(small.dots.count == 1 && small.marked.isEmpty)
        #expect(large.marked.count == 1 && large.dots.isEmpty)
        #expect(large.marked.first?.look.painted == true && large.marked.first?.number == 2)
    }

    @Test func aNeverUsedHoldHasItsOutlineOnlyFrom12() {
        let small = Self.parts(11.9, count: 0), large = Self.parts(12.01, count: 0)
        #expect(small.marked.isEmpty && small.dots.isEmpty)
        #expect(large.marked.first?.look.isFaint == true && large.marked.first?.number == nil)
        #expect(large.marked.first?.look.dash == [2, 3])
    }

    @Test func theNumberStandsOnTheHoldFrom16() {
        func numbered(_ side: CGFloat) -> Int {
            HoldHighlightDrawing.numbered(Self.parts(side, count: 3).marked, from: WallUsageMarks.numbersFrom).count
        }
        #expect(numbered(15.9) == 0)
        #expect(numbered(16.01) == 1)
        #expect(HoldHighlightDrawing.numbered(Self.parts(20, count: 3).marked).isEmpty, "the editor's stay at 24")
    }

    @Test func theLegendNamesNeverOnlyWhileAnOutlineIsDrawn() {
        let unused = Self.hold(10), used = Self.hold(40, at: 0.2)
        let unit = WallUsageMarks.unit([unused, used], counts: [used.id: 1])
        #expect(!WallUsageMarks.drawsUnused(unit, size: Self.size))
        #expect(WallUsageMarks.drawsUnused(unit, size: CGSize(width: 2000, height: 2000)))
        #expect(UsageLegend.steps(showsNever: false).map(\.name) == ["1", "2–3", "4–5", "6+"])
        #expect(UsageLegend.steps(showsNever: true).map(\.name) == ["Never", "1", "2–3", "4–5", "6+"])
        #expect(!UsageLegend.words(showsNever: false).contains("never"))
        #expect(UsageLegend.words(showsNever: true).contains("never used"))
    }

    @Test func aHoldOutOfSightIsNotDrawnAndAKeptOneNeverIs() {
        let near = Self.hold(40, at: 0.2), far = Self.hold(40, at: 0.8)
        let kept = HoldTapSupport.hold(0.2, 0.5, radius: 0.02, kept: true)
        let unit = WallUsageMarks.unit([near, far, kept], counts: [near.id: 1, far.id: 1, kept.id: 1])
        #expect(unit.count == 2)
        let parts = WallUsageMarks.parts(unit, size: Self.size, seen: CGRect(x: 100, y: 0, width: 400, height: 1000))
        #expect(parts.marked.count == 1)
        #expect(abs((parts.marked.first?.box.midX ?? 0) - 100) < 0.5)
    }

    @Test func theTappedLabelKeepsClearOfTwoToolsAndTheLegend() {
        let visible = CGRect(x: 0, y: 0, width: 400, height: 300)
        let cloud = HoldTapButtons(showsHeat: true).frames(in: visible, notice: .zero)
        #expect(cloud.contains(CGRect(x: 8, y: 260, width: 162, height: 32)))
        #expect(cloud.contains(CGRect(x: 8, y: 216, width: 126, height: 38)))
        let colours = HoldTapButtons(showsHeat: true, legend: CGSize(width: 230, height: 46)).frames(in: visible, notice: .zero)
        #expect(colours.contains(CGRect(x: 8, y: 246, width: 230, height: 46)))
        #expect(colours.contains(CGRect(x: 8, y: 202, width: 82, height: 38)))
    }

    @Test func theColoursWaitUntilTheBouldersAreKnown() {
        var heat = PanelHeat(isOn: true, wantsColours: true, isKnown: false)
        #expect(!heat.showsColours && heat.coloursLegend == nil)
        heat.isKnown = true
        #expect(heat.showsColours && heat.coloursLegend == heat.legendSize)
        heat.wantsColours = false
        #expect(!heat.showsColours && heat.coloursLegend == nil)
    }
}
