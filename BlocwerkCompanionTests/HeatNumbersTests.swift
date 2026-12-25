import Foundation
import Testing
@testable import Blocwerk

/// Where the heat map's numbers stand, and which ones have room.
struct HeatNumbersTests {
    private static let size = CGSize(width: 400, height: 800)

    private static func hold(_ x: Double, _ y: Double, radius: Double = 0.02) -> HoldsDocumentHold {
        HoldTapSupport.hold(x, y, radius: radius)
    }

    private static func discs(_ used: [(HoldsDocumentHold, Int)], _ size: CGSize = size) -> [HeatNumbers.Disc] {
        HeatNumbers(
            holds: used.map(\.0), counts: Dictionary(uniqueKeysWithValues: used.map { ($0.0.id, $0.1) }), size: size,
            width: { CGFloat("\($0)".count) * 8 }).discs
    }

    @Test func theDiscStandsToTheUpperRightAndGrowsWithThreeDigits() throws {
        let one = try #require(Self.discs([(Self.hold(0.5, 0.5), 7)]).first)
        #expect(abs(one.center.x - 206.8) < 0.001 && abs(one.center.y - 386.4) < 0.001)
        #expect(one.radius == 10 && one.count == 7)
        #expect(Self.discs([(Self.hold(0.5, 0.5), 123)]).first?.radius == 16)
    }

    @Test func atTheEdgeItStaysWhole() throws {
        let corner = try #require(Self.discs([(Self.hold(1, 0), 3)]).first)
        #expect(corner.center == CGPoint(x: 389, y: 11))
    }

    @Test func theBusiestGoesFirstThenTheLarger_AndAnUnusedOneHasNone() {
        let discs = Self.discs([
            (Self.hold(0.2, 0.5), 2), (Self.hold(0.8, 0.5, radius: 0.03), 2), (Self.hold(0.5, 0.2), 9), (Self.hold(0.5, 0.8), 0),
        ])
        #expect(discs.map(\.count) == [9, 2, 2])
        #expect(discs[1].center.x > discs[2].center.x)
    }

    /// 20 points apart two discs of 20 would touch; zoomed in, both have room.
    @Test func aNumberWithoutRoomIsLeftOutUntilOneZoomsIn() {
        let pair = [(Self.hold(0.5, 0.5), 2), (Self.hold(0.55, 0.5), 5)]
        #expect(Self.discs(pair).map(\.count) == [5])
        #expect(Self.discs(pair, CGSize(width: 1000, height: 2000)).map(\.count) == [5, 2])
    }
}
