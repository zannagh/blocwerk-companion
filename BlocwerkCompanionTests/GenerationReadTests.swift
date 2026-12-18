import Foundation
import Testing
@testable import Blocwerk

/// The two reads of the wall as it was: what the instance answers, and where the app asks.
struct GenerationReadTests {
    private let wall = WallFixtureIDs.wide
    private let boulder = WallFixtureIDs.pinky
    private let thenJSON = """
        {"generation":2,"holds":[{"id":"00000000-0000-4000-8000-0000000000a0","panelId":"00000000-0000-4000-8000-0000000000c0",\
        "generation":2,"x":0.4,"y":0.3,"radius":0.02,"color":null,"category":"Hand","handType":null,"onKickboard":false,\
        "virtual":false,"kept":false,"stackedOn":null,"shape":[{"dx":0.01,"dy":0.02}],"control":null,"holes":null,"pull":null,\
        "product":null,"squeeze":null}],"boulderHolds":[{"holdId":"00000000-0000-4000-8000-0000000000a0","type":"Start",\
        "usage":"HandAndFoot"}],"missingHolds":1}
        """
    private let panelsJSON = """
        {"generation":2,"panels":[{"id":"00000000-0000-4000-8000-0000000000c0","col":0,"row":0,"generation":2,"sha":null,\
        "type":"image/jpeg"}]}
        """

    @Test func theAnswersDecodeAsTheDocumentsSpellThem() throws {
        let then = try DocumentDecoder.decode(BoulderThen.self, from: Data(thenJSON.utf8))
        #expect(then.generation == 2 && then.missingHolds == 1)
        #expect(then.holds.map(\.id) == [GenerationFixtures.onCentre])
        #expect(then.holds.first?.panelId == GenerationFixtures.centre && then.holds.first?.shape?.count == 1)
        #expect(then.boulderHolds == [BouldersDocumentHold(holdId: GenerationFixtures.onCentre, type: "Start", usage: "HandAndFoot")])
        let panels = try DocumentDecoder.decode(GenerationPanels.self, from: Data(panelsJSON.utf8))
        #expect(panels.generation == 2 && panels.panels.map(\.id) == [GenerationFixtures.centre])
        #expect(panels.panels.first?.sha == nil)
    }

    @Test func aBoulderWithNoOlderStateDecodesWithoutAGeneration() throws {
        let json = #"{"generation":null,"holds":[],"boulderHolds":[],"missingHolds":0}"#
        let then = try DocumentDecoder.decode(BoulderThen.self, from: Data(json.utf8))
        #expect(then.generation == nil && then.holds.isEmpty)
    }

    @Test func theReadsUseTheDeviceRoutes() async throws {
        let (thenJSON, panelsJSON) = (self.thenJSON, self.panelsJSON)
        let (session, base) = StubURLProtocol.session { request in
            (200, Data(((request.url?.path() ?? "").hasSuffix("/then") ? thenJSON : panelsJSON).utf8))
        }
        let reads = HTTPGenerationReadService(
            client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session))
        #expect(try await reads.then(wall, boulderId: boulder).generation == 2)
        #expect(try await reads.panels(wall, generation: 2).panels.count == 1)
        let prefix = "/api/v1/walls/\(WallPaths.id(wall))/"
        #expect(StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" } == [
            "GET \(prefix)boulders/\(WallPaths.id(boulder))/then", "GET \(prefix)generations/2/panels",
        ])
    }

    @Test func theFixturesAnswerLikeAnInstanceWithoutTheRoutes() async {
        let stub = StubGenerationReadService(source: FixtureWallDataSource())
        await #expect(throws: APIError.self) {
            _ = try await stub.then(WallFixtureIDs.wide, boulderId: WallFixtureIDs.pinky)
        }
    }
}
