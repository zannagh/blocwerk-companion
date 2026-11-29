import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct BoulderActionTests {
    private let wall = WallFixtureIDs.wide
    private let boulder = WallFixtureIDs.pinky
    private let state = #"{"proposal":{"id":"8a0d2b70-35a3-4a4f-9a4e-3a7f0d4f2c11","proposedGrade":"6C","proposedByUserId":null,"proposedByName":"Sam","createdAt":"2026-11-28T10:00:00Z"},"canPropose":true,"canResolve":true}"#

    @Test func theActionsUseTheDeviceRoutesAndBodies() async throws {
        let state = self.state
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url?.path() ?? ""
            if path.hasSuffix("/accept") {
                return (409, Data(#"{"message":"The proposal changed meanwhile."}"#.utf8))
            }
            if path.hasSuffix("/archive") {
                return (409, Data(#"{"message":"Only a historic boulder can be archived."}"#.utf8))
            }
            return (200, Data((path.contains("grade-proposal") ? state : "{}").utf8))
        }
        let actions = HTTPBoulderActionService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session))
        try await actions.publish(wall, boulderId: boulder)
        let open = try #require(try await actions.proposal(wall, boulderId: boulder).proposal)
        #expect(open.proposedGrade == "6C" && open.proposedByName == "Sam")
        let request = UUID()
        _ = try await actions.propose(wall, boulderId: boulder, grade: "7A", requestId: request)
        await #expect(throws: BoulderActionError.changed("The proposal changed meanwhile.")) {
            _ = try await actions.accept(wall, boulderId: boulder, proposal: open)
        }
        await #expect(throws: BoulderActionError.refused("Only a historic boulder can be archived.")) {
            try await actions.setArchived(wall, boulderId: boulder, archived: true)
        }
        let recorded = StubURLProtocol.recorded(for: base)
        let prefix = "/api/v1/walls/\(WallPaths.id(wall))/boulders/\(WallPaths.id(boulder))/"
        #expect(recorded.map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" } == [
            "POST \(prefix)publish", "GET \(prefix)grade-proposal", "POST \(prefix)grade-proposal",
            "POST \(prefix)grade-proposal/\(WallPaths.id(open.id))/accept", "POST \(prefix)archive",
        ])
        let proposeBody = try JSONDecoder().decode([String: String].self, from: recorded[2].httpBody ?? Data())
        #expect(proposeBody == ["grade": "7A", "clientRequestId": WallPaths.id(request)])
        let acceptBody = try JSONDecoder().decode([String: String].self, from: recorded[3].httpBody ?? Data())
        #expect(acceptBody == ["expectedGrade": "6C"])
    }

    @Test func aChangedProposalIsReadAgainAndExplained() async {
        let stub = StubBoulderActionService()
        let model = BoulderActionsModel(wallId: wall, boulderId: boulder)
        #expect(await model.propose(stub, grade: "6C"))
        let first = model.proposal?.proposal
        // Someone else proposes another grade meanwhile; the reader still sees the first.
        _ = try? await stub.propose(wall, boulderId: boulder, grade: "7A", requestId: UUID())
        await model.accept(stub)
        #expect(model.failure == "The proposal changed meanwhile.")
        #expect(model.proposal?.proposal?.proposedGrade == "7A" && model.proposal?.proposal != first)
        await model.accept(stub)
        #expect(model.failure == nil && model.proposal?.proposal == nil)
    }

    @Test func withoutAServiceItSaysSo() async {
        let model = BoulderActionsModel(wallId: wall, boulderId: boulder)
        #expect(!(await model.publish(nil)))
        #expect(model.failure == BoulderActionError.notAvailable.errorDescription)
    }
}
