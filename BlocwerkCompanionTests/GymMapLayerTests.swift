import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// Mats, climbing walls, stairs and thick walls: how they are read, ordered, measured and tapped.
@MainActor
struct GymMapLayerTests {
    private typealias Samples = GymMapSamples
    private typealias Layers = GymMapLayerSamples

    @Test func allPartsAreRead() throws {
        let floor = try Layers.floor(Layers.json(Layers.parts))
        #expect(floor.climbing.map(\.id) == [Samples.id("c001")] && floor.climbing[0].points.count == 4)
        #expect(floor.mats.map(\.id) == [Samples.id("c002")])
        #expect(floor.stairs.map(\.turn) == [30] && floor.stairs[0].height == 5)
    }

    @Test(arguments: ["", #""climbing":null,"mats":null,"stairs":null,"#, #""climbing":7,"mats":"x","stairs":{},"#])
    func aMissingNullOrOddPartIsEmpty(more: String) throws {
        let floor = try Layers.floor(Layers.json(more))
        #expect(floor.climbing.isEmpty && floor.mats.isEmpty && floor.stairs.isEmpty)
        #expect(floor.name == "Ground" && floor.sections.count == 2 && floor.walls[0].thickness == .normal)
    }

    @Test func anEntryThatCannotBeReadIsLeftOutAlone() throws {
        let zone = { (end: String) in #"{"id":"\#(Samples.id(end))","points":\#(Layers.square)}"# }
        let floor = try Layers.floor(Layers.json("""
            "mats":[\(zone("c001")),null,{"id":"no"},5,\(zone("c002"))],
            "stairs":[{"id":"\(Samples.id("c003"))","x":1,"y":1,"width":"wide","height":1,"turn":0}],
            """))
        #expect(floor.mats.map(\.id) == [Samples.id("c001"), Samples.id("c002")] && floor.stairs.isEmpty)
    }

    @Test(arguments: [
        (#""thickness":"thin","#, GymMapThickness.thin), (#""thickness":"thick","#, .thick), (#""thickness":"normal","#, .normal),
        (#""thickness":"huge","#, .normal), (#""thickness":3,"#, .normal), (#""thickness":null,"#, .normal),
    ])
    func aWallsThickness(field: String, thickness: GymMapThickness) throws {
        let json = Samples.json.replacingOccurrences(of: #""points":[{"x":12,"#, with: field + #""points":[{"x":12,"#)
        #expect(try Layers.floor(json).walls.map(\.thickness) == [thickness])
    }

    @Test func theFieldsThereWereStayStrict() {
        let json = Samples.json.replacingOccurrences(of: #""walls":[{"#, with: #""walls":[null,{"#)
        #expect(throws: DecodingError.self) { try Layers.floor(json) }
    }

    @Test func theLayersLieInOrder() {
        #expect(GymMapLayer.allCases == [
            .floor, .mats, .sections, .climbing, .stairs, .outline, .walls, .open, .dots, .words,
        ])
    }

    @Test func stairCornersTurnAroundTheMiddle() {
        let stairs = { (turn: Double) in
            GymMapStairs(id: Samples.id("c003"), x: 10, y: 20, width: 4, height: 2, turn: turn)
        }
        #expect(GymMapFeatures.corners(of: stairs(0)) == [
            CGPoint(x: 8, y: 19), CGPoint(x: 12, y: 19), CGPoint(x: 12, y: 21), CGPoint(x: 8, y: 21),
        ])
        // A quarter turn clockwise: the left at the top goes to the right at the top.
        let turned = GymMapFeatures.corners(of: stairs(90)).map { CGPoint(x: $0.x.rounded(), y: $0.y.rounded()) }
        #expect(turned == [CGPoint(x: 11, y: 18), CGPoint(x: 11, y: 22), CGPoint(x: 9, y: 22), CGPoint(x: 9, y: 18)])
    }

    @Test func theStepsHaveThreeLimits() {
        #expect(GymMapFeatures.steps(height: 6, scale: 100) == 10, "one every 0.6 units")
        #expect(GymMapFeatures.steps(height: 6, scale: 4) == 6, "four points apart at least")
        #expect(GymMapFeatures.steps(height: 600, scale: 100) == 60 && GymMapFeatures.steps(height: 0.1, scale: 1) == 2)
        #expect(GymMapFeatures.steps(height: 1e300, scale: 90) == 60)
    }

    @Test func theWallWidths() {
        let widths = { (scale: CGFloat) in
            [GymMapThickness.thin, .normal, .thick].map { GymMapFeatures.width(of: $0, scale: scale) }
        }
        #expect(widths(1) == [2, 3.5, 5.5])
        let large: [CGFloat] = [17, 34, 56]
        #expect(zip(widths(100), large).allSatisfy { abs($0 - $1) < 0.001 })
    }

    @Test func aTapGoesByTheSectionsAlone() async {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(GymMapLayerSamples.json(GymMapLayerSamples.parts).utf8)) }
        let model = GymMapModel(
            gymId: Samples.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
        model.sections = Samples.sections
        await model.load()
        model.resize(CGSize(width: 400, height: 600))
        let tap = { (x: CGFloat, y: CGFloat) in _ = model.tap(model.viewport.screen(CGPoint(x: x, y: y))) }
        tap(3, 22)
        #expect(model.openId == nil, "a mat opens nothing")
        tap(10, 24)
        #expect(model.openId == nil, "stairs open nothing")
        tap(3, 3)
        #expect(model.openId == Samples.cave, "a climbing wall is its section's")
    }

    @Test func aNameStaysInsideTheShownPart() {
        let square = [CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 0), CGPoint(x: 10, y: 10), CGPoint(x: 0, y: 10)]
        let part = GymMapGeometry.cut(square, to: CGRect(x: 5, y: -5, width: 20, height: 20))
        #expect(GymMapGeometry.box(part) == CGRect(x: 5, y: 0, width: 5, height: 10))
        #expect(GymMapGeometry.cut(square, to: CGRect(x: 20, y: 20, width: 5, height: 5)).isEmpty)
        #expect(GymMapWords.versions(name: "", count: nil).isEmpty)
    }
}
