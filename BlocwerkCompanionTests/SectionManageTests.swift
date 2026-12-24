import Foundation
import Testing
@testable import Blocwerk

/// What the people who run a gym do to its sections: the routes, the words of a refusal, and when it is offered.
@MainActor
struct SectionManageTests {
    private nonisolated static let gym = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a001")!
    private nonisolated static let section = UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000e001")!
    private nonisolated static let sections = "/api/v1/gyms/6b1b0c2e-1111-4a6f-9c11-00000000a001/sections"
    private nonisolated static let page = "\(sections)/6b1b0c2e-1111-4a6f-9c11-00000000e001"
    private nonisolated static let at = "2026-12-20T09:30:00.1234567+00:00"
    private nonisolated static let list =
        #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"Slab","isClosed":false,"hasArchive":true,"boulders":[],"mayAdd":true,"mayManage":true,"lastReset":{"at":"\#(at)","boulders":2}}"#

    private func service(_ answer: @escaping @Sendable (URLRequest) -> (Int, String)) -> (APIGymService, URL) {
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = answer(request)
            return (status, Data(text.utf8))
        }
        return (APIGymService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func body(_ request: URLRequest?) throws -> [String: String] {
        try JSONDecoder().decode([String: String].self, from: request?.httpBody ?? Data())
    }

    @Test func aResetIsUndoneByExactlyTheTimeThatWasSent() async throws {
        let (service, base) = service { request in
            (200, request.httpMethod == "GET" ? Self.list : #"{"broughtBack":2,"left":0}"#)
        }
        let read = try #require(try await service.boulders(of: Self.section, in: Self.gym, archived: false))
        #expect(read.mayManage == true && read.lastReset?.boulders == 2)
        let model = SectionManageModel(gymId: Self.gym, sectionId: Self.section, service: service)
        #expect(await model.undo(try #require(read.lastReset)))
        #expect(model.said == "2 boulders brought back.")
        let sent = StubURLProtocol.recorded(for: base).last
        #expect(sent?.url?.path() == "\(Self.page)/undo-reset")
        #expect(try body(sent) == ["at": Self.at])
    }

    @Test func eachChangeGoesToItsRoute() async throws {
        let (service, base) = service { request in
            request.url!.path().hasSuffix("/reset") ? (200, #"{"archived":3}"#) : (204, "")
        }
        let model = SectionManageModel(gymId: Self.gym, sectionId: Self.section, service: service)
        model.name = " Slab two "
        #expect(await model.rename())
        #expect(await model.reset())
        #expect(await model.setClosed(true))
        #expect(await model.setClosed(false))
        let asked = StubURLProtocol.recorded(for: base)
        #expect(asked.map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
            == ["PUT \(Self.page)", "POST \(Self.page)/reset", "POST \(Self.page)/close", "POST \(Self.page)/open"])
        #expect(try body(asked.first) == ["name": "Slab two"])
    }

    @Test func theNameTypedStaysWhenTheSectionIsReadAgain() throws {
        let (service, _) = service { _ in (204, "") }
        let read = try DocumentDecoder.decode(SectionBoulders.self, from: Data(Self.list.utf8))
        let model = SectionManageModel(gymId: Self.gym, sectionId: Self.section, service: service)
        model.open(on: read)
        #expect(model.name == "Slab" && !model.canRename(from: "Slab"))
        model.name = "Slab two"
        model.open(on: read)
        #expect(model.name == "Slab two" && model.canRename(from: "Slab"))
        model.name = String(repeating: "a", count: 70)
        #expect(model.name.count == SectionManageModel.nameLimit)
        model.name = "  "
        #expect(!model.canRename(from: "Slab"))
    }

    @Test func aRefusalKeepsTheInstancesWords() async {
        let (service, _) = service { _ in (400, #"{"message":"This gym already has a section with this name."}"#) }
        let model = SectionManageModel(gymId: Self.gym, sectionId: Self.section, service: service)
        model.name = "Cave"
        #expect(await model.rename() == false)
        #expect(model.error == "This gym already has a section with this name.")
        let adding = SectionAddModel(gymId: Self.gym, service: service)
        adding.name = "Cave"
        #expect(await adding.add() == nil)
        #expect(adding.error == "This gym already has a section with this name." && adding.name == "Cave")
    }

    @Test func aSectionIsAdded() async throws {
        let (service, base) = service { request in
            request.httpMethod == "POST" ? (200, #"{"id":"6b1b0c2e-1111-4a6f-9c11-00000000e001","name":"Slab"}"#)
                : (200, #"[{"id":"6b1b0c2e-1111-4a6f-9c11-00000000e003","name":"Old barn"}]"#)
        }
        let model = SectionAddModel(gymId: Self.gym, service: service)
        #expect(model.closed == nil && !model.canAdd)
        await model.load()
        #expect(model.closed?.map(\.name) == ["Old barn"])
        model.name = "Slab"
        #expect(await model.add()?.id == Self.section)
        #expect(model.name.isEmpty)
        let asked = StubURLProtocol.recorded(for: base)
        #expect(asked.compactMap { $0.url?.path() } == ["\(Self.sections)/closed", Self.sections])
        #expect(try body(asked.last) == ["name": "Slab"])
    }

    @Test(arguments: [403, 404])
    func anOlderInstanceOrALostRoleOffersNothing(status: Int) async {
        let gone = Recorder<Bool>()
        let (service, _) = service { _ in gone.all.isEmpty ? (200, "[]") : (status, "") }
        let model = SectionAddModel(gymId: Self.gym, service: service)
        await model.load()
        #expect(model.closed == [])
        _ = gone.add(true)
        await model.load()
        #expect(model.closed == nil)
    }
}
