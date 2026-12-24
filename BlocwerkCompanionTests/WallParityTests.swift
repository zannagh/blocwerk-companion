import Foundation
import Testing
@testable import Blocwerk

struct WallParityTests {
    @Test func linkHintReadsLikeTheWeb() {
        #expect(WallLinkStatus(panelCount: 2, linkCount: 0, isFinalized: false).headline
            == "2 panels · no holds linked across them")
        #expect(WallLinkStatus(panelCount: 3, linkCount: 1, isFinalized: false).headline
            == "3 panels · 1 hold pair linked across them")
        #expect(WallLinkStatus(panelCount: 2, linkCount: 4, isFinalized: false).headline
            == "2 panels · 4 hold pairs linked across them")
    }

    @Test func linkHintShowsOnUnfinalizedMultiPanelWallsOnly() {
        #expect(WallLinkStatus(panelCount: 2, linkCount: 0, isFinalized: false).showsHint)
        #expect(!WallLinkStatus(panelCount: 2, linkCount: 0, isFinalized: true).showsHint)
        #expect(!WallLinkStatus(panelCount: 1, linkCount: 0, isFinalized: false).showsHint)
    }

    @Test func pagesFollowTheWebCarousel() {
        #expect(WallPage.allCases == [.activity, .members, .overview, .boulders, .details])
        #expect(WallPage.allCases.map(\.webView) == ["settings", "members", nil, nil, "details"])
    }

    @Test func membersComeFromTheWallList() async {
        let id = UUID(uuidString: "5c97d764-de30-4729-876a-057113711c6a")!
        let body = #"[{"id":"5c97d764-de30-4729-876a-057113711c6a","name":"Wide","memberCount":2,"hasPhoto":false,"photoSha":null}]"#
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path() == WallPaths.meWalls ? (200, Data(body.utf8)) : (404, Data())
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let http = HTTPWallDataSource(
            client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
        #expect(await http.facts(id) == WallFacts(memberCount: 2, isGuest: false))
        #expect(await http.facts(UUID()) == WallFacts(isGuest: false))
        #expect(await FixtureWallDataSource().facts(id) == WallFacts(isGuest: false, linkPairs: []))
    }

    @Test(arguments: [("Admin", true), ("Moderator", true), ("Member", false)])
    func theRoleSaysWhoMayEditHolds(role: String, may: Bool) {
        let wall = MeWall(id: UUID(), name: "Wide", memberCount: 2, hasPhoto: false, photoSha: nil, role: role)
        #expect(wall.mayEditHolds == may)
    }

    @MainActor
    @Test func theWallPageLoadsItsFacts() async {
        let model = WallViewModel(wallId: WallFixtureIDs.wide)
        await model.load(from: FixtureWallDataSource())
        #expect(model.state == .loaded)
        #expect(model.facts == WallFacts(isGuest: false, linkPairs: []))
    }
}
