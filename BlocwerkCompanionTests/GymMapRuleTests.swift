import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Blocwerk

/// The map's rules without a page: ages, shapes, the view, the panel's heights, dots and the filter.
struct GymMapRuleTests {
    private let square = [CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 0), CGPoint(x: 10, y: 10), CGPoint(x: 0, y: 10)]

    @Test(arguments: [
        (0, "Set today", GymMapAge.fresh), (1, "Set yesterday", .fresh), (7, "Set 7 days ago", .fresh), (8, "Set 8 days ago", .month),
        (13, "Set 13 days ago", .month), (14, "Set 2 weeks ago", .month), (28, "Set 4 weeks ago", .month), (29, "Set 4 weeks ago", .older),
        (59, "Set 8 weeks ago", .older), (60, "Set 2 months ago", .older),
    ])
    func anAgeHasItsWordsAndColour(days: Int, words: String, age: GymMapAge) {
        #expect(GymMapAge.setAgo(days) == words && GymMapAge(days: days) == age)
    }

    @Test func aDayToComeCountsAsTodayAndNoneAsNone() {
        let today = GymMapSamples.today
        #expect(GymMapAge.days(today.adding(days: 3), today: today) == 0)
        #expect(GymMapAge.days(nil, today: today) == nil && GymMapAge(days: nil) == .undated)
    }

    @Test func shapes() {
        #expect(GymMapGeometry.contains(square, CGPoint(x: 5, y: 5)) && !GymMapGeometry.contains(square, CGPoint(x: 11, y: 5)))
        #expect(GymMapGeometry.room(square, CGPoint(x: 2, y: 5)) == 2 && GymMapGeometry.room(square, CGPoint(x: -1, y: 5)) == -1)
        #expect(GymMapGeometry.heart(square) == CGPoint(x: 5, y: 5))
        // The middle of an L's box lies outside it: its heart does not.
        let bent = [(0, 0), (10, 0), (10, 2), (2, 2), (2, 10), (0, 10)].map { CGPoint(x: $0.0, y: $0.1) }
        #expect(!GymMapGeometry.contains(bent, CGPoint(x: 5, y: 5)) && GymMapGeometry.contains(bent, GymMapGeometry.heart(bent)))
    }

    @Test func theViewFitsAboveWhatIsCoveredAndKeepsItsLimits() {
        let size = CGSize(width: 220, height: 400)
        let insets = EdgeInsets(top: 40, leading: 10, bottom: 100, trailing: 10)
        let view = GymMapViewport.fit(CGRect(x: 0, y: 0, width: 10, height: 10), in: size, insets: insets, most: 60)
        #expect(view.scale == 20 && view.screen(CGPoint(x: 5, y: 5)) == CGPoint(x: 110, y: 170))
        #expect(view.floor(view.screen(CGPoint(x: 3, y: 4))) == CGPoint(x: 3, y: 4))
        let floor = CGSize(width: 10, height: 10)
        let finger = CGPoint(x: 100, y: 150)
        let closer = view.zoomed(by: 2, around: finger, least: 20, in: size, floor: floor)
        #expect(closer.scale == 40 && closer.floor(finger) == view.floor(finger))
        #expect(view.zoomed(by: 100, around: finger, least: 20, in: size, floor: floor).scale == GymMapViewport.most)
        #expect(view.zoomed(by: 0.001, around: finger, least: 20, in: size, floor: floor).scale == 4)
        let lost = view.panned(by: CGSize(width: 9_999, height: -9_999), in: size, floor: floor)
        #expect(lost.x == 110 && lost.y == 0, "the middle of the view stays on the floor")
    }

    @Test func thePanelStopsAtThreeHeights() {
        let heights = GymMapLevel.allCases.map { $0.height(stage: 600, head: 74) }
        #expect(heights == [74, 336, 592] && GymMapLevel.low.height(stage: 600, head: 180) == 180)
        // A tall head on a small screen leaves part of the map, and a boulder's card is as high as its buttons.
        #expect(GymMapLevel.half.height(stage: 300, head: 150) == 168)
        #expect(GymMapLevel.half.height(stage: 600, head: 90, content: 80) == 170)
        #expect(GymMapLevel.half.height(stage: 300, head: 150, content: 400) == 292)
        let end = { (from: GymMapLevel, height: CGFloat, went: CGFloat) in from.snapped(ended: height, went: went, stage: 600, head: 74) }
        #expect(end(.low, 300, 226) == .half && end(.low, 130, 56) == .half && end(.low, 100, 26) == .low)
        #expect(end(.half, 100, -236) == .low && end(.full, 80, -512) == .low && end(.full, 600, 50) == .full)
    }

    @Test func aSmallFloorStandsInTheFreePartNotUnderThePanel() {
        let size = CGSize(width: 390, height: 600)
        let box = CGRect(x: 1, y: 1, width: 24, height: 32)
        let insets = EdgeInsets(top: 38, leading: 10, bottom: 310, trailing: 10)
        let centred = Centring(box: box, insets: insets)
        // Dragged far down and zoomed far out, the floor still stands in the middle of what the panel leaves.
        let lost = GymMapViewport(scale: 4, x: 0, y: 0)
            .panned(by: CGSize(width: 0, height: 9_999), in: size, floor: CGSize(width: 25, height: 33), centred: centred)
        let free = CGRect(x: 10, y: 38, width: 370, height: 252)
        let shown = CGRect(x: lost.x + box.minX * 4, y: lost.y + box.minY * 4, width: 24 * 4, height: 32 * 4)
        #expect(abs(shown.midX - free.midX) < 0.001 && abs(shown.midY - free.midY) < 0.001)
        // A floor larger than the free part moves freely, but keeps the middle of the free part on it: pulled far down
        // it cannot lie under the panel, whose top is at 290.
        let floor = CGSize(width: 25, height: 33)
        let near = GymMapViewport(scale: 20, x: 0, y: 0).panned(by: CGSize(width: 5, height: 5), in: size, floor: floor, centred: centred)
        #expect(near.x == 5 && near.y == 5)
        let down = GymMapViewport(scale: 20, x: 0, y: 0).panned(by: CGSize(width: 0, height: 9_999), in: size, floor: floor, centred: centred)
        #expect(down.y + box.minY * 20 <= free.midY, "the floor's top edge is below the middle of the free part")
        let up = GymMapViewport(scale: 20, x: 0, y: 0).panned(by: CGSize(width: 0, height: -9_999), in: size, floor: floor, centred: centred)
        #expect(up.y + box.maxY * 20 >= free.midY, "the floor's bottom edge is above the middle of the free part")
    }

    @Test func dotsShowAndAreMet() {
        let dot = { (end: String, section: UUID, x: CGFloat) in
            GymMapDot(id: GymMapSamples.id(end), sectionId: section, at: CGPoint(x: x, y: 0), colors: ["red"], grade: nil)
        }
        let dots = [dot("d001", GymMapSamples.cave, 1), dot("d002", GymMapSamples.slab, 3)]
        var picture = GymMapPicture(floorId: GymMapSamples.ground, outline: nil, walls: [], labels: [], patches: [], dots: dots)
        #expect(GymMapDot.shown(in: picture, scale: 10).count == dots.count, "the whole floor's scale is not known")
        picture.wholeScale = 10
        #expect(GymMapDot.shown(in: picture, scale: 11.4).isEmpty, "the whole floor has names alone")
        #expect(GymMapDot.shown(in: picture, scale: 11.6).count == dots.count)
        picture.isFiltered = true
        #expect(GymMapDot.shown(in: picture, scale: 10).count == dots.count)
        (picture.isFiltered, picture.open) = (false, dots[0].sectionId)
        #expect(GymMapDot.shown(in: picture, scale: 10) == dots.filter { $0.sectionId == dots[0].sectionId })
        let shown = { GymMapDot.tappable(dots, scale: $0, open: $1, isFiltered: $2).count }
        #expect(shown(10, nil, false) == 0 && shown(10, GymMapSamples.cave, false) == 1)
        #expect(shown(21, nil, false) == 2 && shown(10, nil, true) == 2)
        let view = GymMapViewport(scale: 10, x: 0, y: 0)
        #expect(GymMapDot.nearest(dots, to: CGPoint(x: 21, y: 0), in: view)?.id == dots[1].id)
        #expect(GymMapDot.nearest(dots, to: CGPoint(x: 53, y: 0), in: view) == nil)
        #expect(GymMapDot.takesWhiteLetters(on: 0x1040A0) && !GymMapDot.takesWhiteLetters(on: 0xF0D020))
    }

    @Test func dotsGrowSmoothlyFromTinyToLarge() {
        let radius = { (scale: CGFloat, chosen: Bool) in GymMapDot.radius(scale: scale, isChosen: chosen) }
        #expect(radius(1, false) == 2.75 && radius(10, false) == 2.75)
        #expect(radius(21, false) == 13 && radius(40, false) == 13)
        // Halfway between 10 and 21 the smoothstep is at its middle.
        #expect(abs(radius(15.5, false) - 7.875) < 0.001)
        #expect(radius(1, true) == 7 && radius(21, true) == 13 && radius(15.5, true) > 7)
        #expect(GymMapDot.radius(scale: 1, isLarge: true) == 13)
        #expect(!GymMapDot.showsGrade(scale: 20.9) && GymMapDot.showsGrade(scale: 21) && GymMapDot.showsGrade(scale: 1, isLarge: true))
    }

    @Test func theFilterGoesByColoursAndTheReadersScale() {
        let font = GymMapFilter(colors: ["red", "blue"], from: "6A", to: "6B")
        #expect(font.matches(color: "blue", grade: "6B", usesFont: true) && !font.matches(color: "green", grade: "6A", usesFont: true))
        #expect(!font.matches(color: "red", grade: "6C", usesFont: true) && !font.matches(color: "red", grade: nil, usesFont: true))
        #expect(!font.matches(color: nil, grade: "6A", usesFont: true) && GymMapFilter().matches(color: nil, grade: nil, usesFont: true))
        // 5+ and 6A both read V2.
        #expect(GymMapFilter(from: "V2", to: "V2").matches(color: nil, grade: "5+", usesFont: false))
        #expect(GymMapFilter.grades(of: ["6A", "5+", nil], usesFont: false) == ["V2"])
        #expect(font.words == "Red, Blue · 6A to 6B" && GymMapFilter(from: "6A").words == "6A and up")
    }

    @Test func oneBoundTakesTheOtherAlong() {
        let grades = ["6A", "6B", "7A"]
        var filter = GymMapFilter(to: "6A")
        filter.setEasiest("7A", in: grades)
        #expect(filter == GymMapFilter(from: "7A", to: "7A"))
        filter.setHardest("6B", in: grades)
        #expect(filter == GymMapFilter(from: "6B", to: "6B"))
        filter.dropGone(colors: [], grades: ["6A"])
        #expect(!filter.isSet)
    }
}
