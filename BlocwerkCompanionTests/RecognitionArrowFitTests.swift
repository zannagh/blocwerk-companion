import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// How an arrow is fitted among the holds. The website's cases (`test/js/pull-arrow-fit.test.mjs`), so that both draw alike.
struct RecognitionArrowFitTests {
    /// Of usual size: one unit is one point.
    private let usual = RecognitionArrow.Measures(meanRadius: 15)
    private let down = CGVector(dx: 0, dy: 1)

    /// A square hold's box, 40 wide unless said otherwise.
    private func box(_ x: Double, _ y: Double, half: Double = 20) -> CGRect {
        CGRect(x: x - half, y: y - half, width: 2 * half, height: 2 * half)
    }

    private func outline(_ box: CGRect) -> [CGPoint] {
        [
            CGPoint(x: box.minX, y: box.minY), CGPoint(x: box.maxX, y: box.minY), CGPoint(x: box.maxX, y: box.maxY),
            CGPoint(x: box.minX, y: box.maxY),
        ]
    }

    private func fit(
        half: Double = 20, isUnsure: Bool = false, among others: [CGRect] = [], width: Double = 1000, height: Double = 1000
    ) -> RecognitionArrow? {
        .fit(
            centre: CGPoint(x: 100, y: 100), outline: outline(box(100, 100, half: half)), direction: down, radius: half,
            isUnsure: isUnsure, measures: usual, others: others.map { RecognitionOutline(outline($0)) },
            photo: CGSize(width: width, height: height))
    }

    private func length(_ arrow: RecognitionArrow?) -> Double? {
        arrow.map { (($0.tip.y - $0.start.y) * 1000).rounded() / 1000 }
    }

    @Test func itStartsOutsideItsOutlineAndIsAsLongAsTheHoldIsLargeWithinLimits() {
        let arrow = fit()
        #expect(arrow?.start == CGPoint(x: 100, y: 124.5) && length(arrow) == 17 && usual.head(length: 17) == 6.4)
        #expect(length(fit(half: 5)) == 15 && length(fit(half: 5, isUnsure: true)) == 23 && length(fit(half: 90)) == 27)
    }

    /// It starts at 124.5: tips at 141.5, 138.1, 134.7 and, at its shortest, 134.5, each with 2.5 of air below.
    @Test(arguments: [(145, 17), (142, 13.6), (138, 10.2), (137.1, 10), (136, nil), (121, nil)] as [(Double, Double?)])
    func aNeighbourInTheWayMakesItShorterAndACloseOneLeavesItOut(top: Double, expected: Double?) {
        #expect(length(fit(among: [box(100, top + 20)])) == expected)
    }

    @Test(arguments: [(144, 17), (143, 13.6), (138, 10.2), (137.1, 10), (136, nil)] as [(Double, Double?)])
    func thePhotosEdgeCountsLikeANeighbour(height: Double, expected: Double?) {
        #expect(length(fit(height: height)) == expected)
        let sign = RecognitionArrow.question(below: box(100, 100), measures: usual)
        #expect(!sign.isFree(of: [], on: CGSize(width: 1000, height: 139.9), measures: usual))
        #expect(sign.isFree(of: [], on: CGSize(width: 1000, height: 140), measures: usual))
    }

    /// A barb reaches 5.12 to the side.
    @Test func theHeadKeepsClearOfTheEdgeBesideIt() {
        #expect(length(fit(width: 108)) == 17 && fit(width: 105) == nil)
    }

    /// It starts at 112.5, and is 23 long where there is room.
    @Test(arguments: [(140, 23), (135, 18.4), (131.5, 16), (130, nil)] as [(Double, Double?)])
    func dashesNeedMoreToBeRead(top: Double, expected: Double?) {
        #expect(length(fit(half: 8, isUnsure: true, among: [box(100, top + 20)])) == expected)
    }

    @Test func aNeighbourBesideTheShaftCountsByTheAirAroundTheLines() {
        #expect(fit(among: [box(121, 140)]) == nil)
        #expect(length(fit(among: [box(130, 140)])) == 17)
    }

    @Test func insideALargeNeighbourItIsLeftOut() {
        #expect(fit(among: [box(100, 100, half: 200)]) == nil)
    }

    /// The website keeps the photo's pixels and makes the lengths smaller; here the photo grows.
    @Test func zoomedInMoreFits() {
        let holds = [
            RecognitionHold(id: 1, box: CGRect(x: 0.2, y: 0.2, width: 0.1, height: 0.1), pull: .sure(down)),
            RecognitionHold(id: 2, box: CGRect(x: 0.2, y: 0.33, width: 0.1, height: 0.1)),
        ]
        let layout = { (side: Double) in RecognitionLayout(holds: holds, size: CGSize(width: side, height: side)) }
        #expect(layout(400).arrows[1] == nil && layout(1600).arrows[1] != nil)
        // The chosen hold has its full arrow whatever lies there.
        #expect(layout(400).fullArrow(holds[0]).map { abs($0.tip.y - $0.start.y - 17.25) < 1e-9 } == true)
    }

    @Test func theQuestionMarkStandsBelowTheHoldOrNowhere() {
        let sign = RecognitionArrow.question(below: box(100, 100), measures: usual)
        #expect(sign.isQuestion && sign.tip == CGPoint(x: 100, y: 130) && usual.questionRadius == 7.5)
        #expect(sign.lies(over: RecognitionOutline(outline(box(100, 155))), measures: usual))
        // 7.5 of its own and 2.5 of air.
        #expect(sign.lies(over: RecognitionOutline(outline(box(100, 159.9))), measures: usual))
        #expect(!sign.lies(over: RecognitionOutline(outline(box(100, 160.1))), measures: usual))
    }

    @Test func theEdgeIsTheFarSideAlsoWhereTheCentreLiesOutside() {
        let centre = CGPoint(x: 100, y: 100)
        let square = outline(box(100, 100))
        #expect(RecognitionGeometry.edge(of: square, from: centre, along: CGVector(dx: 1, dy: 0)) == 20)
        let slant = CGVector(dx: 0.5.squareRoot(), dy: 0.5.squareRoot())
        #expect(abs(RecognitionGeometry.edge(of: square, from: centre, along: slant) - 20 * 2.squareRoot()) < 1e-9)
        let bay = outline(CGRect(x: 110, y: 80, width: 20, height: 40))
        #expect(RecognitionGeometry.edge(of: bay, from: centre, along: CGVector(dx: 1, dy: 0)) == 30)
        // Nothing that way: the radius.
        let arrow = RecognitionArrow.make(
            centre: centre, outline: bay, direction: CGVector(dx: -1, dy: 0), radius: 20, length: 17, measures: usual)
        #expect(arrow.start == CGPoint(x: 75.5, y: 100))
    }

    @Test func theHeadEndsAtTheTipWithABarbOnEachSide() {
        let ends = RecognitionArrow(start: .zero, tip: CGPoint(x: 0, y: 8)).headEnds(usual)
        #expect(abs(ends.0.x + 3.84) < 1e-9 && abs(ends.1.x - 3.84) < 1e-9 && abs(ends.0.y - 3.2) < 1e-9)
    }

    @Test func linesAreSmallerWhereTheHoldsAreSmallAndVolumesSayNothingAboutThat() {
        let scale = { (halves: [Double], volume: Double?) in
            let size = CGSize(width: 1000, height: 1000)
            let hold = { (id: Int, half: Double, isVolume: Bool) in
                RecognitionHold(id: id, box: CGRect(x: 0, y: 0, width: half / 500, height: half / 500), isVolume: isVolume)
            }
            let holds = halves.enumerated().map { hold($0, $1, false) } + (volume.map { [hold(99, $0, true)] } ?? [])
            return (RecognitionLayout(holds: holds, size: size).measures.scale * 1000).rounded() / 1000
        }
        #expect(scale([15], nil) == 1 && scale([3], nil) == 0.55 && scale([90], nil) == 1.15)
        #expect(scale([15], 400) == 1 && scale([], nil) == 1)
    }
}
