import Foundation
import Testing
@testable import Blocwerk

private struct FakeSetterReads: SetterReadService {
    var prefillAnswer: RevisePrefill?
    var metaAnswer: [BoulderMeta] = []

    func prefill(_ wallId: UUID, boulderId: UUID) async throws -> RevisePrefill {
        guard let prefillAnswer else {
            throw APIError.status(404)
        }
        return prefillAnswer
    }

    func meta(_ wallId: UUID) async throws -> [BoulderMeta] {
        metaAnswer
    }
}

@MainActor
struct RevisePrefillTests {
    private func revise() async throws -> BoulderEditorModel {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        model.prepare(with: wall)
        return model
    }

    @Test func theLineagePickIsTakenWithItsGuessesAndNotes() async throws {
        let model = try await revise()
        let grid = try #require(model.grid)
        let panel = try #require(grid.panels.last)
        let holds = grid.pickable(on: panel).prefix(2).map(\.id)
        #expect(holds.count == 2)
        let prefill = RevisePrefill(
            holds: [
                RevisePrefillHold(holdId: holds[0], type: "Top", usage: "HandAndFoot", guessed: true),
                RevisePrefillHold(holdId: holds[1], type: "Normal", usage: "FootOnly", guessed: false),
            ],
            unmappedCount: 2, splitCount: 1, startPanelId: panel.id)
        await model.applyPrefill(from: FakeSetterReads(prefillAnswer: prefill))
        #expect(model.picks == [holds[0]: HoldRole(kind: .top, usage: .handAndFoot), holds[1]: HoldRole(kind: .normal, usage: .footOnly)])
        #expect(model.guessed == [holds[0]] && model.unmappedCount == 2 && model.splitCount == 1)
        #expect(model.shownPanel == panel)
        #expect(model.draft(isDraft: false).confirmsHolds == nil)
        // Confirming the guess (picking its role again) signs off the holds: they are sent even if unchanged.
        model.choose(.top, for: holds[0])
        #expect(model.guessed.isEmpty)
        let draft = model.draft(isDraft: false)
        #expect(draft.confirmsHolds == true)
        let body = SetterRequest.revise(draft, original: draft, wallId: WallFixtureIDs.wide, requestId: UUID()).2
        #expect(body["holds"] != nil)
    }

    @Test func withoutTheReadTheDocumentsPickStays() async throws {
        let model = try await revise()
        let before = model.picks
        await model.applyPrefill(from: FakeSetterReads())
        #expect(model.picks == before && model.unmappedCount == nil && model.guessed.isEmpty)
    }

    @Test func theBouldersSettersAreTickedButNotSentUntilChanged() async throws {
        let model = try await revise()
        let setter = UUID()
        let meta = BoulderMeta(
            boulderId: WallFixtureIDs.pinky, createdByUserId: setter, setterIds: [setter], hasBetaVideo: false,
            needsReview: false, canEdit: true)
        await model.preTickSetters(from: FakeSetterReads(metaAnswer: [meta]))
        #expect(model.selectedSetters == [setter] && model.setterList == nil)
        model.setSetter(UUID(), on: true)
        #expect(model.setterList?.count == 2)
    }

    @Test func theReadsUseTheDeviceRoutes() async throws {
        let wall = WallFixtureIDs.wide
        let boulder = WallFixtureIDs.pinky
        let (session, base) = StubURLProtocol.session { request in
            let path = request.url?.path() ?? ""
            if path.hasSuffix("/revise-prefill") {
                return (200, Data(#"{"holds":[],"unmappedCount":0,"splitCount":0,"startPanelId":null}"#.utf8))
            }
            return (200, Data(#"[{"boulderId":"\#(WallPaths.id(boulder))","createdByUserId":null,"setterIds":[],"hasBetaVideo":true,"needsReview":false,"canEdit":false}]"#.utf8))
        }
        let reads = HTTPSetterReadService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session))
        #expect(try await reads.prefill(wall, boulderId: boulder).startPanelId == nil)
        #expect(try await reads.meta(wall).first?.hasBetaVideo == true)
        let paths = StubURLProtocol.recorded(for: base).compactMap { $0.url?.path() }
        #expect(paths == [
            "/api/v1/walls/\(WallPaths.id(wall))/boulders/\(WallPaths.id(boulder))/revise-prefill",
            "/api/v1/walls/\(WallPaths.id(wall))/boulder-meta",
        ])
    }
}
