import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The overview's "Manage this wall" rows by role, and what leaving the wall is called.
@MainActor
struct WallManageItemTests {
    @Test func anAdminGetsEveryPage() {
        #expect(WallManageItem.rows(isAdmin: true, mayEditHolds: true, hasPreparedPhotos: false) == WallManageItem.allCases)
    }

    @Test func aModeratorGetsTheHoldPagesAndTheSettings() {
        #expect(WallManageItem.rows(isAdmin: false, mayEditHolds: true, hasPreparedPhotos: true) == [.settings, .editHolds, .linkHolds])
    }

    @Test func aPlainMemberRunsNothing() {
        #expect(WallManageItem.rows(isAdmin: false, mayEditHolds: false, hasPreparedPhotos: true).isEmpty)
        #expect(WallManageItem.rows(isAdmin: nil, mayEditHolds: false, hasPreparedPhotos: false).isEmpty)
    }

    @Test func preparedPhotosCanBeContinuedWhileTheRoleIsNotKnown() {
        #expect(WallManageItem.rows(isAdmin: nil, mayEditHolds: false, hasPreparedPhotos: true) == [.panelPhotos])
    }

    @Test func onlyAnAdminGetsTheWallBorder() {
        #expect(WallManageItem.rows(isAdmin: true, mayEditHolds: false, hasPreparedPhotos: false).contains(.border))
        for isAdmin in [false, nil] {
            #expect(!WallManageItem.rows(isAdmin: isAdmin, mayEditHolds: true, hasPreparedPhotos: true).contains(.border))
        }
    }

    @Test func everyRowLeadsToItsOwnPageOfTheWall() {
        let wall = UUID()
        let routes = WallManageItem.allCases.map { $0.route(wall) }
        #expect(routes == [.wallSettings(wall), .panelPhotos(wall), .wallScan(wall), .holdEditor(wall), .panelLinks(wall), .wallBorder(wall)])
    }

    /// The wall list says who owns the wall, also the saved one without a connection. A read that fails later changes
    /// nothing; a wall that is missing from a list that was read, or another account, does.
    @Test func theFactsStayUntilAnotherAnswerComes() async {
        let answer = Mutex<(Int, String)>((200, Self.list(owned: true)))
        let (session, base) = StubURLProtocol.session { request in
            let (status, text) = request.url?.path() == WallPaths.meWalls ? answer.withLock { $0 } : (404, "")
            return (status, Data(text.utf8))
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let source = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
        let model = WallViewModel(wallId: WallFixtureIDs.wide)
        await model.reloadFacts(from: source)
        #expect(model.facts.isOwner == true && model.facts.isAdmin == true && model.facts.memberCount == 2)
        answer.withLock { $0 = (500, "") }
        await model.reloadFacts(from: source)
        #expect(model.facts.isOwner == true && model.facts.isAdmin == true && model.facts.mayEditHolds == true)
        answer.withLock { $0 = (200, "[]") }
        await model.reloadFacts(from: source)
        #expect(model.facts.isOwner == nil && model.facts.isAdmin == nil && model.facts.memberCount == nil)
        answer.withLock { $0 = (200, Self.list(owned: false)) }
        await model.reloadFacts(from: source)
        #expect(model.facts.isOwner == false)
        model.forgetFacts()
        #expect(model.facts == .unknown)
    }

    private static func list(owned: Bool) -> String {
        #"[{"id":"\#(WallPaths.id(WallFixtureIDs.wide))","name":"Wide","memberCount":2,"hasPhoto":false,"photoSha":null,"role":"Admin","isOwner":\#(owned)}]"#
    }

    @Test func theOwnerDeletesAndEveryoneElseLeaves() async throws {
        let owner = UUID()
        let settings = try await StubWallAdminService(source: FixtureWallDataSource(), readerId: owner).settings(WallFixtureIDs.wide)
        #expect(WallEndText.title(settings, readerId: owner, hasFailed: false) == "Delete wall")
        #expect(WallEndText.title(settings, readerId: UUID(), hasFailed: false) == "Leave wall")
        #expect(WallEndText.title(settings, readerId: nil, hasFailed: false) == "Leave wall")
        #expect(WallEndText.title(nil, readerId: owner, hasFailed: false) == nil)
        #expect(WallEndText.title(nil, readerId: owner, hasFailed: true) == "Leave wall")
        #expect(WallEndText.title(isOwner: true) == "Delete wall" && WallEndText.title(isOwner: false) == "Leave wall")
    }
}
