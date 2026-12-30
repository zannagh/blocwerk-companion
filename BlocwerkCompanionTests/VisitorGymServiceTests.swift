import Foundation
import Testing
@testable import Blocwerk

/// The visitor's service and the gym's model in front of the four routes.
@MainActor
struct VisitorGymServiceTests {
    private typealias Samples = VisitorGymSamples

    @Test func readsAreAnsweredFromTheVisitorsRoutes() async throws {
        let (api, _) = Samples.api()
        let service = VisitorGymService(api: api)
        #expect(try await service.gym(Samples.gym)?.name == "Hall")
        #expect(try await service.sections(of: Samples.gym)?.map(\.name) == ["Cave", "Slab"])
        #expect(try await service.map(of: Samples.gym)?.boulders == [])
        let section = try await service.boulders(of: Samples.cave, in: Samples.gym, archived: false)
        #expect(section?.boulders.map(\.id) == [Samples.boulder] && section?.hasArchive == false)
        #expect(try await service.boulder(Samples.boulder, in: Samples.gym)?.sectionName == "Cave")
        #expect(service.cacheIdentity.hasPrefix("visitor https://"))
    }

    @Test func whatNeedsAnAccountSendsNothing() async throws {
        let (api, base) = Samples.api()
        let service = VisitorGymService(api: api)
        let (gym, id) = (Samples.gym, Samples.cave)
        #expect(try await service.boulders(of: id, in: gym, archived: true) == nil)
        #expect(try await service.climbedIn(limit: 3) == nil)
        #expect(try await service.mine() == nil)
        #expect(try await service.gradeDisputes(of: id, in: gym) == nil)
        #expect(try await service.comments(on: id, in: gym) == nil)
        #expect(try await service.climbs(in: gym).isEmpty)
        #expect(try await service.walls(of: gym).isEmpty)
        #expect(try await service.closedSections(of: gym) == nil)
        #expect(try await service.search(name: "ha", town: "").isEmpty)
        #expect(try await service.similar(grade: "6A", levelId: nil, holdColor: "red", in: id, of: gym).isEmpty)
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
    }

    @Test func everyChangeIsRefusedWithoutARequest() async {
        let (api, base) = Samples.api()
        let service = VisitorGymService(api: api)
        let (gym, id) = (Samples.gym, Samples.cave)
        let input = SectionBoulderInput(grade: nil, holdColor: "red", name: "B")
        let reset = SectionLastReset(at: "", boulders: 1)
        await refused { _ = try await service.add(input, to: id, in: gym) }
        await refused { try await service.change(id, in: gym, to: input) }
        await refused { try await service.setArchived(id, in: gym, archived: true) }
        await refused { _ = try await service.bringBackAll(with: id, in: gym) }
        await refused { _ = try await service.addSection("N", to: gym) }
        await refused { try await service.rename(id, in: gym, to: "N") }
        await refused { try await service.setClosed(id, in: gym, closed: true) }
        await refused { try await service.reset(id, in: gym) }
        await refused { _ = try await service.undoReset(reset, of: id, in: gym) }
        #expect(StubURLProtocol.recorded(for: base).isEmpty)
    }

    private func refused(_ write: () async throws -> Void) async {
        do {
            try await write()
            Issue.record("the write went through")
        } catch {
            #expect(error as? APIError == .unauthorized)
        }
    }

    private func loaded() async -> (VisitorGymModel, URL) {
        let (api, base) = Samples.api()
        let model = VisitorGymModel(gymId: Samples.gym, api: api)
        await model.load()
        model.map.resize(CGSize(width: 400, height: 600))
        return (model, base)
    }

    private func read(_ section: UUID, with model: VisitorGymModel) async throws {
        _ = try await model.service.boulders(of: section, in: Samples.gym, archived: false)
    }

    @Test func aLoadIsOneRequest() async {
        let (model, base) = await loaded()
        #expect(StubURLProtocol.recorded(for: base).count == 1 && model.map.isShown && model.gym?.name == "Hall")
        await model.load()
        #expect(StubURLProtocol.recorded(for: base).count == 2 && model.loads == 2)
    }

    @Test func dotsAreTheOpenSectionsAndGoWithIt() async throws {
        let (model, _) = await loaded()
        let map = model.map
        let floor = try #require(map.floor)
        try await read(Samples.cave, with: model)
        #expect(map.dots(of: floor).isEmpty, "nothing is open")
        map.open(Samples.cave)
        try await read(Samples.cave, with: model)
        #expect(map.dots(of: floor).map(\.sectionId) == [Samples.cave])
        try await read(Samples.slab, with: model)
        #expect(map.dots(of: floor).map(\.sectionId) == [Samples.cave], "a late read of another changes nothing")
        map.open(Samples.slab)
        #expect(map.dots(of: floor).isEmpty)
        try await read(Samples.slab, with: model)
        #expect(map.dots(of: floor).map(\.sectionId) == [Samples.slab])
        map.close()
        #expect(map.dots(of: floor).isEmpty)
    }

    @Test func thereIsNoFilter() async throws {
        let (model, _) = await loaded()
        model.map.open(Samples.cave)
        try await read(Samples.cave, with: model)
        #expect(!model.map.colors.isEmpty && !model.map.isFilterable)
    }

    @Test func anErrorKeepsTheGymAndAGoneOneDoesNotStay() async {
        let (api, _) = Samples.turns([(200, Samples.gymJSON), (500, ""), (404, "")])
        let model = VisitorGymModel(gymId: Samples.gym, api: api)
        await model.load()
        await model.load()
        #expect(model.gym != nil && model.error == VisitorGymModel.unavailable && model.map.isShown)
        await model.load()
        #expect(model.gym == nil && model.isMissing && model.error == nil && !model.map.isShown)
    }
}
