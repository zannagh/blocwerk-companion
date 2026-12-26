import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// What the map does when what it shows has changed under it, and what stands above it.
@MainActor
struct GymMapSettleTests {
    private typealias Samples = GymMapSamples

    private func loaded() async -> GymMapModel {
        let (session, base) = StubURLProtocol.session { _ in (200, Data(Samples.json.utf8)) }
        let model = GymMapModel(
            gymId: Samples.gym, service: APIGymService(client: APIClient(baseURL: base, session: session)))
        model.sections = Samples.sections
        await model.load()
        model.resize(CGSize(width: 400, height: 600))
        return model
    }

    @Test func theViewIsFramedAgainWhenTheOpenSectionGoes() async {
        let model = await loaded()
        model.open(Samples.cave)
        #expect(model.isPart)
        model.sections = Samples.sections.filter { $0.id != Samples.cave }
        #expect(model.openId == nil && !model.isPart && model.level == .low)
    }

    @Test func theFloorFollowsAnOpenSectionThatMoved() async throws {
        let model = await loaded()
        model.open(Samples.cave)
        let map = try #require(try DocumentDecoder.decode(GymMapResponse.self, from: Data(Samples.json.utf8)).map)
        let (ground, up) = (map.floors[0], map.floors[1])
        let cave = try #require(ground.sections.first { $0.id == Samples.cave })
        model.show(GymMapDocument(floors: [Self.floor(ground, []), Self.floor(up, up.sections + [cave])]))
        #expect(model.floor?.id == Samples.up && model.openId == Samples.cave && model.isPart)
    }

    private static func floor(_ floor: GymMapFloor, _ sections: [GymMapArea]) -> GymMapFloor {
        GymMapFloor(
            id: floor.id, name: floor.name, width: floor.width, height: floor.height, outline: floor.outline,
            walls: floor.walls, sections: sections, labels: floor.labels)
    }

    @Test func whatTheShutPanelWouldHideIsSaidAboveTheMap() {
        var gym = Gym(id: Samples.gym, name: "Hall", address: "")
        #expect(GymMapNotice.of(gym: gym, error: nil, mapFailed: false).isEmpty)
        gym.isHidden = true
        #expect(GymMapNotice.of(gym: gym, error: "No.", sectionsError: "No sections.", mapFailed: true) == [
            GymMapNotice(text: "No."), GymMapNotice(text: "No sections."), GymMapNotice(text: "The map could not be loaded."),
            GymMapNotice(text: GymMapNotice.hidden, isError: false),
        ])
    }

    @Test func sectionsThatFailedKeepThePageWithoutTheMap() async {
        let (session, base) = StubURLProtocol.session { _ in (500, Data()) }
        let client = APIClient(baseURL: base, session: session)
        let model = GymPageModel(
            gymId: Samples.gym, service: APIGymService(client: client), log: APIActivityService(client: client))
        #expect(!model.lacksSections)
        await model.load()
        #expect(model.lacksSections)
    }
}
