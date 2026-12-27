import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// What stands in a section's pill, and the boulders a visitor's whole floor is drawn with.
@MainActor
struct GymMapPillNumberTests {
    private typealias Samples = GymMapSamples

    /// d001 sent and d002 flashed by the reader; the Cave also holds d003, an attempt.
    private func model(isVisitor: Bool = false, overview: [GymMapBoulder] = []) async throws -> GymMapModel {
        let text = Samples.json
            .replacingOccurrences(of: #""name":"B","grade":"6A""#, with: #""name":"B","myBest":"Send","grade":"6A""#)
            .replacingOccurrences(of: #""name":"B","grade":"7A""#, with: #""name":"B","myBest":"Flash","grade":"7A""#)
            .replacingOccurrences(of: #""name":"B","grade":null"#, with: #""name":"B","myBest":"Attempt","grade":null"#)
        let (session, base) = StubURLProtocol.session { _ in (200, Data(text.utf8)) }
        let model = GymMapModel(
            gymId: Samples.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)),
            isVisitor: isVisitor)
        model.sections = Samples.sections
        model.overview = overview
        let response = try DocumentDecoder.decode(GymMapResponse.self, from: Data(text.utf8))
        if isVisitor {
            model.show(response.map)
        } else {
            await model.load()
        }
        return model
    }

    private func count(_ model: GymMapModel) -> String? {
        model.picture(today: Samples.today)?.patches.first { $0.id == Samples.cave }?.count
    }

    @Test func signedInItIsWhatIsSentOrFlashedOfWhatShows() async throws {
        let model = try await model()
        #expect(count(model) == "2/3")
        model.narrow(GymMapFilter(colors: ["red"]))
        #expect(count(model) == "1/1", "only those that match the filter")
        model.narrow(GymMapFilter(colors: ["blue"]))
        #expect(count(model) == nil, "a section that shows none has no number")
        #expect(model.picture(today: Samples.today)?.patches.first?.isPale == true)
    }

    /// All standing boulders of the section, placed or not, as the web's card: the floor's field does not move it.
    @Test func aVisitorsNumberIsTheSectionsOwnCountWhateverTheFloorsFieldHolds() async throws {
        let some = try DocumentDecoder.decode(GymMapResponse.self, from: Data(Samples.json.utf8)).boulders
        let two = some.filter { $0.sectionId == Samples.cave }.prefix(2)
        #expect(count(try await model(isVisitor: true, overview: Array(two))) == "3")
        #expect(count(try await model(isVisitor: true)) == "3", "an older server: the same")
    }

    @Test func aVisitorsDotsAreThoseOfTheFloorInsideADrawnSectionOnly() async throws {
        let all = try DocumentDecoder.decode(GymMapResponse.self, from: Data(Samples.json.utf8)).boulders
        let model = try await model(isVisitor: true, overview: all)
        let floor = try #require(model.floor)
        // d001 lies in the Cave; d002 outside it, d003 and d004 have no place, d005 is in a section that is not listed.
        #expect(model.dots(of: floor).map(\.id) == [Samples.id("d001")])
        #expect(model.dots(of: floor).allSatisfy { $0.checks == 0 }, "no sent marks")
        #expect(try await self.model(isVisitor: true).dots(of: floor).isEmpty, "without the field: as before")
    }

    @Test func theOpenSectionsOwnReadWinsForAVisitor() async throws {
        let model = try await model(isVisitor: true)
        let own = [GymMapBoulder(
            id: Samples.id("d009"), sectionId: Samples.cave, name: "N", grade: "5", holdColor: "red", setOn: nil,
            place: GymMapPoint(x: 3, y: 3))]
        model.open(Samples.cave)
        model.take(own, of: Samples.cave)
        #expect(model.dots(of: try #require(model.floor)).map(\.id) == [Samples.id("d009")])
    }

    @Test(arguments: [
        (#","mapBoulders":[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000d001","sectionId":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"B","grade":null,"holdColor":null,"setOn":null,"place":{"x":1,"y":2}}]"#, 1),
        (#","mapBoulders":[]"#, 0),
        ("", 0),
    ])
    func theFloorsFieldReadsPresentEmptyAndAbsent(extra: String, count: Int) throws {
        let json = #"{"id":"\#(Samples.gym)","name":"Hall","address":"Street 1"\#(extra)}"#
        let gym = try DocumentDecoder.decode(VisitorGym.self, from: Data(json.utf8))
        #expect(gym.mapBoulders.count == count)
        #expect(gym.mapBoulders.first?.place == GymMapPoint(x: 1, y: 2) || count == 0)
    }
}
