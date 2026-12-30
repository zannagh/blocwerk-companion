import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// A boulder's place on the section's map: where a tap puts it, and when it is sent.
@MainActor
struct SectionSpotTests {
    private typealias Samples = GymMapSamples

    private func boulder(_ end: String) -> SectionBoulder {
        SectionBoulder(
            id: Samples.id(end), name: end, grade: "6A", holdColor: "red", setOn: nil, rule: nil, isTakenDown: false, myBest: nil)
    }

    private func section(_ boulders: [SectionBoulder] = [], id: UUID = GymMapSamples.cave) -> SectionBoulders {
        SectionBoulders(id: id, name: "Cave", isClosed: false, hasArchive: false, boulders: boulders)
    }

    /// The map of `GymMapSamples`; the cave lies from 0,0 to 10,10. A stage of 280 shows it at 20 points per unit.
    private func model(section: UUID = GymMapSamples.cave, boulderId: UUID? = nil) -> SectionSpotModel {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(GymMapSamples.json.utf8)) }
        let service = APIGymService(client: APIClient(baseURL: base, session: session))
        return SectionSpotModel(gymId: Samples.gym, sectionId: section, boulderId: boulderId, service: service)
    }

    private func detail(_ more: String) throws -> SectionBoulderDetail {
        try SectionStyleSamples.detail(SectionStyleSamples.detailJSON(more))
    }

    @Test func aTapInsideTheSectionIsAPlaceAndOneOutsideIsNot() async throws {
        let model = model()
        #expect(model.place(at: .zero) == nil, "before the map is read")
        await model.load(for: section())
        model.map.resize(CGSize(width: 280, height: 280))
        let place = try #require(model.place(at: model.map.viewport.screen(CGPoint(x: 4, y: 7))))
        #expect(abs(place.x - 4) < 0.001 && abs(place.y - 7) < 0.001)
        #expect(model.place(at: model.map.viewport.screen(CGPoint(x: 10.5, y: 7))) == nil)
        #expect(model.inside(GymMapPoint(x: 15, y: 15)) == nil && model.inside(nil) == nil)
    }

    @Test func aSectionTheMapDoesNotDrawAsksForNoPlace() async {
        let model = model(section: Samples.slab)
        await model.load(for: section(id: Samples.slab))
        #expect(model.map.spot == nil)
    }

    @Test func theOthersAreShownWithoutTheBoulderItself() async {
        let model = model(boulderId: Samples.id("d001"))
        await model.load(for: section([boulder("d001"), boulder("d002")]))
        let others = model.others(and: [boulder("d002"), boulder("d009")])
        #expect(others.map(\.id) == [Samples.id("d002"), Samples.id("d009")])
    }

    @Test func aNewBoulderTakesItsPlaceAlongAndTheNextOneHasNone() {
        var form = SectionBoulderForm(usesFont: true)
        form.color = "red"
        #expect(form.input()?.place == nil && form.input()?.clearPlace == nil)
        form.put(GymMapPoint(x: 4, y: 7))
        #expect(form.input()?.place == GymMapPoint(x: 4, y: 7) && form.input()?.clearPlace == nil)
        form.put(nil)
        #expect(form.input()?.place == nil && form.input()?.clearPlace == nil)
        form.put(GymMapPoint(x: 4, y: 7))
        form.next()
        #expect(form.place == nil)
    }

    @Test func aChangeSendsThePlaceOnlyWhenItWasMoved() throws {
        var form = SectionBoulderForm(of: try detail(#","place":{"x":2.5,"y":3}"#), usesFont: true)
        #expect(form.place == GymMapPoint(x: 2.5, y: 3))
        #expect(form.input()?.place == nil && form.input()?.clearPlace == nil)
        form.put(GymMapPoint(x: 4, y: 7))
        #expect(form.input()?.place == GymMapPoint(x: 4, y: 7) && form.input()?.clearPlace == nil)
        form.put(nil)
        let sent = try JSONEncoder().encode(form.input())
        let body = try #require(try JSONSerialization.jsonObject(with: sent) as? [String: Any])
        #expect(body["clearPlace"] as? Bool == true && body["place"] == nil)
    }

    @Test func anOlderInstancesBoulderHasNoPlace() throws {
        #expect(try detail("").place == nil)
        #expect(try detail(#","place":null"#).place == nil)
    }
}
