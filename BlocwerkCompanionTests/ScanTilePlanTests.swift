import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

struct ScanTilePlanTests {
    /// A 4032 x 3024 photo with 1536 px tiles: level 1 is 3 x 2 tiles, level 2 is 6 x 4 without `1_1`.
    private func panel(crop: [Double]? = nil, level2: [String]? = nil) -> ScanViewPanel {
        let one = Dictionary(uniqueKeysWithValues: (0..<3).flatMap { c in (0..<2).map { r in ("\(c)_\(r)", "a\(c)\(r)") } })
        let names = level2 ?? (0..<6).flatMap { c in (0..<4).map { r in "\(c)_\(r)" } }.filter { $0 != "1_1" }
        let two = Dictionary(uniqueKeysWithValues: names.map { ($0, "b\($0)") })
        return ScanViewPanel(
            panelId: UUID(), photoSha: "p", width: 4032, height: 3024, tile: 1536, fade: [1.5, 3],
            levels: ["1": one, "2": two], crop: crop)
    }

    @Test(arguments: [(1.0, 0.0), (1.5, 0.0), (2.25, 0.5), (3.0, 1.0), (5.0, 1.0)])
    func strengthFollowsTheFade(zoom: Double, expected: Double) {
        #expect(abs(ScanTilePlan(panel: panel()).strength(atZoom: zoom) - expected) < 1e-9)
    }

    @Test(arguments: [(402.0, 1), (1206.0, 1), (2010.0, 2), (9000.0, 2)])
    func levelIsTheFirstSharpEnough(shownWidth: Double, expected: Int) {
        #expect(ScanTilePlan(panel: panel()).level(shownWidth: shownWidth, displayScale: 3) == expected)
    }

    @Test func aCropNeedsAFinerLevel() {
        // Half the photo laid out 1005 pt wide is the whole one at 2010 pt.
        let plan = ScanTilePlan(panel: panel(crop: [0.25, 0.5, 0.5, 0.5]))
        #expect(plan.level(shownWidth: 1005, displayScale: 3) == 2)
    }

    @Test func areaIsPaddedAndReadThroughTheCrop() {
        let plan = ScanTilePlan(panel: panel(crop: [0.25, 0.5, 0.5, 0.5]))
        let area = plan.area(visible: CGRect(x: 0, y: 0, width: 1, height: 1))
        #expect(abs(area.minX - 0.15 * 4032) < 1e-6)
        #expect(abs(area.minY - 0.4 * 3024) < 1e-6)
        #expect(abs(area.width - 0.7 * 4032) < 1e-6)
        #expect(abs(area.height - 0.7 * 3024) < 1e-6)
    }

    @Test func aCoarserLevelFillsTheGapsOfAFinerOne() {
        let plan = ScanTilePlan(panel: panel())
        // Level 2's tiles 0_0, 1_0, 0_1 and the missing 1_1 lie under level 1's tile 0_0.
        let tiles = plan.tiles(level: 2, area: CGRect(x: 10, y: 10, width: 1400, height: 1400))
        #expect(Set(tiles.map(\.sha)) == ["b0_0", "b1_0", "b0_1", "a00"])
        #expect(tiles.first?.level == 1)
        #expect(tiles.first { $0.sha == "a00" }?.rect == CGRect(x: 0, y: 0, width: 1536, height: 1536))
    }

    @Test func noGapNeedsNoCoarserTile() {
        let tiles = ScanTilePlan(panel: panel()).tiles(level: 2, area: CGRect(x: 2400, y: 10, width: 500, height: 500))
        #expect(tiles.map(\.sha) == ["b3_0"])
    }

    @Test func edgeTilesStopAtThePhoto() {
        let tiles = ScanTilePlan(panel: panel()).tiles(level: 1, area: CGRect(x: 3500, y: 2500, width: 2000, height: 2000))
        #expect(tiles.map(\.rect) == [CGRect(x: 3072, y: 1536, width: 960, height: 1488)])
    }

    @Test func aCropsTilesCoverTheShownPhotoWhereItsHoldsAre() {
        let plan = ScanTilePlan(panel: panel(crop: [0.25, 0.5, 0.5, 0.5]))
        let size = CGSize(width: 800, height: 600)
        // The hold overlay draws a hold at (0.3, 0.6) of the shown photo; the tiles must show the same photo pixel there.
        let pixel = CGRect(x: (0.25 + 0.3 * 0.5) * 4032, y: (0.5 + 0.6 * 0.5) * 3024, width: 0, height: 0)
        let onLayer = plan.layerRect(of: pixel, in: size)
        #expect(abs(onLayer.minX - 0.3 * 800) < 1e-6)
        #expect(abs(onLayer.minY - 0.6 * 600) < 1e-6)
        let whole = plan.layerRect(of: CGRect(x: 0, y: 0, width: 4032, height: 3024), in: size)
        #expect(whole == CGRect(x: -400, y: -600, width: 1600, height: 1200))
    }

    @Test func theViewportFollowsZoomAndPan() {
        let base = CGSize(width: 400, height: 300), size = CGSize(width: 800, height: 600)
        let centred = ZoomViewport.of(base: base, size: size, offset: .zero)
        #expect(centred.zoom == 2)
        #expect(centred.visible == CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5))
        // Content dragged right by 200 pt shows its left half.
        #expect(ZoomViewport.of(base: base, size: size, offset: CGSize(width: 200, height: 0)).visible.minX == 0)
    }
}
