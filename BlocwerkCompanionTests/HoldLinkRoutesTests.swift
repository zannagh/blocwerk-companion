import Foundation
import Testing
@testable import Blocwerk

/// The link tool's and the winner setting's requests: paths, methods and bodies as the instance reads them, and
/// refusals with the instance's own sentence.
struct HoldLinkRoutesTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!
    private let a = UUID(uuidString: "7C000000-0000-4000-8000-000000000001")!
    private let b = UUID(uuidString: "7C000000-0000-4000-8000-000000000002")!
    private let answer = Data(#"{"panelCount":2,"linkCount":1,"linksFinalized":true,"pairs":[["7c000000-0000-4000-8000-000000000001","7c000000-0000-4000-8000-000000000002"]]}"#.utf8)

    private func client(_ status: Int = 200, _ body: Data? = nil) -> (APIClient, URL) {
        let answer = body ?? self.answer
        let (session, base) = StubURLProtocol.session { _ in (status, answer) }
        return (APIClient(baseURL: base, session: session), base)
    }

    @Test func linkPostsBothHoldsAndReadsTheLinksBack() async throws {
        let (client, base) = client()
        let links = try await client.linkHolds(wall, a, b)
        #expect(links.status == WallLinkStatus(panelCount: 2, linkCount: 1, isFinalized: true))
        #expect(HoldLinkPair.from(links.pairs ?? []) == [HoldLinkPair(a: a, b: b)])
        let request = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/hold-links")
        let body = try JSONDecoder().decode(HoldLinkRequest.self, from: try #require(request.httpBody))
        #expect(body == HoldLinkRequest(holdAId: a, holdBId: b))
    }

    @Test func breakingAndFinalizingUseTheirRoutes() async throws {
        let (client, base) = client()
        _ = try await client.unlinkHolds(wall, a, b)
        _ = try await client.finalizeHoldLinks(wall, false)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["DELETE", "PUT"])
        #expect(requests[0].url?.path().hasSuffix("/hold-links/7c000000-0000-4000-8000-000000000001/7c000000-0000-4000-8000-000000000002") == true)
        #expect(requests[0].httpBody == nil)
        #expect(requests[1].url?.path().hasSuffix("/hold-links/finalized") == true)
        let body = try JSONSerialization.jsonObject(with: try #require(requests[1].httpBody)) as? [String: Bool]
        #expect(body == ["finalized": false])
    }

    @Test func aClashIsTheInstancesSentence() async {
        let (client, _) = client(409, Data(#"{"message":"Break that link first."}"#.utf8))
        await #expect(throws: APIError.rejected(message: "Break that link first.")) { try await client.linkHolds(wall, a, b) }
        #expect(PanelLinkText.message(for: APIError.rejected(message: "Break that link first.")) == "Break that link first.")
    }

    @Test func aBare404SaysTheInstanceIsTooOld() async {
        let (client, _) = client(404, Data())
        await #expect(throws: APIError.status(404)) { try await client.finalizeHoldLinks(wall, true) }
        #expect(PanelLinkText.message(for: APIError.status(404)).contains("too old"))
        // Before the write routes, the instance has only GET at …/hold-links: Link is a 405 there.
        #expect(PanelLinkText.message(for: APIError.status(405)).contains("too old"))
    }

    @Test func theWinnerSettingDecodesAndTheChoiceSendsNullForTheDefault() throws {
        let json = #"{"panels":[{"col":0,"row":0,"number":1},{"col":1,"row":0,"number":2}],"chosen":{"col":1,"row":0},"default":{"col":0,"row":0},"isStored":true}"#
        let setting = try JSONDecoder().decode(LinkedHoldWinner.self, from: Data(json.utf8))
        #expect(setting.defaultPanel == LinkedHoldCell(col: 0, row: 0))
        #expect(setting.currentLabel == "Panel 2/2")
        #expect(setting.defaultLabel == "Default: the centre panel (Panel 1/2)")
        let again = try JSONDecoder().decode(LinkedHoldWinner.self, from: JSONEncoder().encode(setting))
        #expect(again == setting)

        let reset = try JSONSerialization.jsonObject(with: JSONEncoder().encode(LinkedHoldWinnerChoice(panel: nil))) as? [String: Any]
        #expect(reset?["panel"] is NSNull)
        let chosen = try JSONSerialization.jsonObject(
            with: JSONEncoder().encode(LinkedHoldWinnerChoice(panel: .init(col: 1, row: 0)))) as? [String: [String: Int]]
        #expect(chosen == ["panel": ["col": 1, "row": 0]])
    }

    @Test func theWinnerRoutesAreGETAndPUT() async throws {
        let json = Data(#"{"panels":[],"chosen":null,"default":null,"isStored":false}"#.utf8)
        let (client, base) = client(200, json)
        let service = HTTPWallAdminService(client: client)
        _ = try await service.linkedHoldWinner(wall)
        _ = try await service.setLinkedHoldWinner(wall, panel: nil)
        let requests = StubURLProtocol.recorded(for: base)
        #expect(requests.map(\.httpMethod) == ["GET", "PUT"])
        #expect(requests.allSatisfy { $0.url?.path().hasSuffix("/linked-hold-winner") == true })
    }
}
