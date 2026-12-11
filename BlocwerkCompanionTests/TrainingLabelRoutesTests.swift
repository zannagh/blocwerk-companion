import Foundation
import Testing
@testable import Blocwerk

/// The labelling routes as the instance reads them, and the draft as it answers it.
struct TrainingLabelRoutesTests {
    private let id = UUID(uuidString: "7F000000-0000-4000-8000-000000000001")!
    private let draftJSON = Data(#"""
        {"stamp":3,"detection":"Done","detectionError":null,"editable":true,"canRetry":false,
        "unchecked":["7f000000-0000-4000-8000-0000000000a1"],"wholeImageChecked":false,
        "holds":[{"id":"7f000000-0000-4000-8000-0000000000a1","x":0.3,"y":0.4,"radius":0.05,"shape":[{"dx":0.01,"dy":0},{"dx":0,"dy":0.01},{"dx":-0.01,"dy":0}],
        "color":"red","category":"Hand","material":"Wood","handType":"Jug","onKickboard":false,"name":null,"detected":true,"volumeHint":false}],
        "areas":[{"id":"7f000000-0000-4000-8000-0000000000b1","kind":"Ignore","reason":"Person","points":[{"x":0.1,"y":0.1},{"x":0.2,"y":0.1},{"x":0.2,"y":0.2}],"needsCheck":true}]}
        """#.utf8)

    private func service(_ status: Int = 200, _ body: Data) -> (HTTPWallTrainingService, URL) {
        let (session, base) = StubURLProtocol.session { _ in (status, body) }
        return (HTTPWallTrainingService(client: APIClient(baseURL: base, session: session)), base)
    }

    @Test func theDraftDecodesWithItsHoldsAndAreas() async throws {
        let (service, base) = service(200, draftJSON)
        let draft = try await service.draft(id)
        #expect(draft.stamp == 3 && draft.holds.first?.shape?.count == 3 && draft.holds.first?.material == "Wood")
        #expect(draft.areas.first?.kind == .ignore && draft.areas.first?.reason == .person && draft.areas.first?.needsCheck == true)
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path().hasSuffix("/projects/7f000000-0000-4000-8000-000000000001/draft") == true)
        let again = try JSONDecoder().decode(TrainingLabelHold.self, from: JSONEncoder().encode(try #require(draft.holds.first)))
        #expect(again == draft.holds.first)
    }

    @Test func savesAndConfirmUseTheirRoutesAndBodies() async throws {
        let (service, base) = service(200, Data(#"{"stamp":4,"version":1}"#.utf8))
        let hold = TrainingLabelHold.added(x: 0.5, y: 0.5)
        _ = try await service.saveDraft(id, TrainingDraftSave(stamp: 3, added: [hold], updated: [], deleted: [id]))
        _ = try await service.saveAreas(id, TrainingAreasSave(
            stamp: 4, areas: [.box(.checked, reason: nil, from: .init(x: 0, y: 0), to: .init(x: 1, y: 1))], wholeImageChecked: true))
        _ = try await service.confirm(id, stamp: 5)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["PUT", "PUT", "POST"])
        #expect(requests.compactMap { $0.url?.lastPathComponent } == ["draft", "areas", "confirm"])
        let draft = try JSONSerialization.jsonObject(with: try #require(requests[0].httpBody)) as? [String: Any]
        #expect(draft?["stamp"] as? Int == 3 && (draft?["added"] as? [[String: Any]])?.first?["category"] as? String == "Hand")
        let areas = try JSONSerialization.jsonObject(with: try #require(requests[1].httpBody)) as? [String: Any]
        #expect((areas?["areas"] as? [[String: Any]])?.first?["kind"] as? String == "Checked" && areas?["wholeImageChecked"] as? Bool == true)
        #expect((try JSONSerialization.jsonObject(with: try #require(requests[2].httpBody)) as? [String: Int]) == ["stamp": 5])
    }

    @Test func aSaveMeanwhileIsTheInstancesSentence() async {
        let stale = "The labels were saved meanwhile from another page. Load the newest labels first."
        let (service, _) = service(409, Data(#"{"message":"\#(stale)"}"#.utf8))
        await #expect(throws: APIError.rejected(message: stale)) {
            _ = try await service.saveDraft(id, TrainingDraftSave(stamp: 1, added: [], updated: [], deleted: []))
        }
    }
}
