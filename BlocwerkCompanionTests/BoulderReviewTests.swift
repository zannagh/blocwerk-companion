import Foundation
import Testing
@testable import Blocwerk

/// What a boulder marked for review says and offers, from `boulder-meta`, and the sign-off's request.
@MainActor
struct BoulderReviewTests {
    private func state(
        needsReview: Bool = true, canEdit: Bool = true, moved: Int?, canArchive: Bool? = nil, historic: Bool = false,
        archived: Bool = false
    ) -> BoulderReviewState? {
        BoulderReviewState(
            meta: BoulderMeta(
                boulderId: UUID(), createdByUserId: nil, setterIds: [], hasBetaVideo: false, needsReview: needsReview,
                canEdit: canEdit, movedHolds: moved, canArchive: canArchive),
            isHistoric: historic, isArchived: archived)
    }

    @Test func confirmIsOfferedOnlyWhenTheInstanceSaysThatNoHoldMoved() {
        #expect(state(moved: 0) == .marked(mayConfirm: true))
        #expect(state(moved: nil) == .marked(mayConfirm: false))
        #expect(state(canEdit: false, moved: nil) == .marked(mayConfirm: false))
        #expect(state(canEdit: true, moved: 1)?.mayConfirm == false)
        #expect(state(moved: 2)?.mayConfirm == false)
    }

    @Test func aMovedHoldIsSaidAndArchiveOnlyOfferedWhereItWorks() {
        #expect(state(moved: 2, canArchive: true) == .moved(2, mayArchive: true))
        #expect(state(moved: 2, canArchive: true)?.mayArchive == true)
        #expect(state(moved: 2, canArchive: false)?.mayArchive == false)
        #expect(state(moved: 2)?.mayArchive == false)
        #expect(state(moved: 0, canArchive: true)?.mayArchive == false)
        #expect(state(moved: 1)?.title.hasPrefix("A hold of this boulder moved") == true)
        #expect(state(moved: 2)?.title.hasPrefix("2 holds of this boulder moved") == true)
    }

    @Test func nothingIsSaidWithoutAMarkOrWhereAnotherNoticeStands() {
        #expect(state(needsReview: false, moved: 0) == nil)
        #expect(state(moved: 2, historic: true) == nil)
        #expect(state(moved: 2, archived: true) == nil)
        #expect(BoulderReviewState(meta: nil, isHistoric: false, isArchived: false) == nil)
    }

    @Test func anOlderInstanceSaysNeitherNumberNorArchive() throws {
        let id = UUID().uuidString
        let older = #"[{"boulderId":"\#(id)","createdByUserId":null,"setterIds":[],"hasBetaVideo":false,"needsReview":true,"canEdit":true}]"#
        let newer = older.replacingOccurrences(of: #""canEdit":true"#, with: #""canEdit":true,"movedHolds":0,"canArchive":true"#)
        let first = try #require(try DocumentDecoder.decode([BoulderMeta].self, from: Data(older.utf8)).first)
        #expect(first.movedHolds == nil && first.canArchive == nil)
        let second = try #require(try DocumentDecoder.decode([BoulderMeta].self, from: Data(newer.utf8)).first)
        #expect(second.movedHolds == 0 && second.canArchive == true)
    }

    @Test func theSignOffUsesItsRouteAndARefusalIsShown() async {
        let (wall, boulder) = (WallFixtureIDs.wide, WallFixtureIDs.pinky)
        let (session, base) = StubURLProtocol.session { _ in (409, Data(#"{"message":"Revise it instead."}"#.utf8)) }
        let service = HTTPBoulderActionService(
            client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session))
        let model = BoulderActionsModel(wallId: wall, boulderId: boulder)
        #expect(!(await model.confirmReview(service)))
        #expect(model.failure == "Revise it instead.")
        let sent = StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
        #expect(sent == ["POST /api/v1/walls/\(WallPaths.id(wall))/boulders/\(WallPaths.id(boulder))/confirm-review"])
    }

    @Test func aNewBoulderSaysWhatIsMissing() async throws {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .create(variantOf: nil))
        model.prepare(with: wall)
        #expect(model.missing == "Choose at least one hold to publish it.")
        model.name = "  "
        #expect(model.missing == "Give it a name to save it, and choose at least one hold to publish it.")
        model.choose(.start, for: try #require(wall.holds?.holds.first).id)
        #expect(model.missing == "Give it a name.")
        model.name = "Crimpy"
        #expect(model.missing == nil && model.canPublish)
        let revise = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: .revise(WallFixtureIDs.pinky))
        revise.prepare(with: wall)
        revise.name = ""
        #expect(revise.missing == nil)
    }
}
