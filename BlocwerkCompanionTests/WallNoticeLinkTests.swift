import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The pages a wall admin's notifications name: the review of a wall's update, and its reports.
@MainActor
struct WallNoticeLinkTests {
    private let wall = UpdateReviewFixture.wallId
    private let origin = URL(string: "https://blocwerk.app")!

    private func link(_ page: String) -> URL {
        URL(string: "https://blocwerk.app/walls/\(WallPaths.id(wall))/\(page)")!
    }

    @Test func aTappedNotificationOpensThePageOverItsWall() throws {
        let pages = [("update", WallRoute.wallUpdate(wall)), ("reports", .wallReports(wall))]
        for (name, route) in pages {
            let path = "/walls/\(WallPaths.id(wall))/\(name)"
            let url = try #require(NotificationTap.url(path: path, instance: "https://blocwerk.app", active: origin, known: [origin]))
            let model = AppLinkModel()
            #expect(model.receive(url, active: origin, known: [origin], signedIn: true))
            #expect(model.pages == [.wall(wall), route])
            #expect(model.webPage == nil && model.wallRequest == nil)
            #expect(route.webPath == path)
            #expect(route.wallId == wall)
        }
    }

    @Test func withoutBeingSignedInThereTheWebPageOpens() {
        for page in ["update", "reports"] {
            let signedOut = AppLinkModel()
            signedOut.receive(link(page), active: origin, known: [], signedIn: false)
            #expect(signedOut.pages == nil && signedOut.webPage?.url == link(page))
            let other = AppLinkModel()
            other.receive(link(page), active: URL(string: "https://self.example")!, known: [origin], signedIn: true)
            #expect(other.pages == nil && other.webPage?.url == link(page))
        }
    }

    @Test func otherPagesOfAWallStayOnTheWeb() {
        for page in ["look-over", "update/details", "reports/7", "updates"] {
            #expect(AppLink.parse(link(page)) == .web(link(page)), "\(page)")
        }
    }

    @Test func anUpdateIsShownFromItsReviewToItsEnd() async {
        for status in [UpdateRunState.running, UpdateRunState.readyToApply, UpdateRunState.applying, UpdateRunState.done, UpdateRunState.failed] {
            let model = await loaded(status: status)
            #expect(model.shown?.status == status)
            #expect(!model.isBeforeReview)
        }
    }

    @Test func anUpdateNotStartedIsSentToTheWebAndADiscardedOneIsNone() async {
        for status in [0, UpdateRunState.readyToStart] {
            let model = await loaded(status: status)
            #expect(model.shown == nil && model.isRead && model.isBeforeReview, "\(status)")
        }
        let discarded = await loaded(status: UpdateRunState.discarded)
        #expect(discarded.shown == nil && discarded.isRead && !discarded.isBeforeReview)
    }

    @Test func noUpdateIsNoFailureAndAnUnreachableInstanceIsOne() async {
        let (none, nowhere) = StubURLProtocol.session { _ in (404, Data()) }
        let model = WallUpdateModel()
        await model.load(wall, from: APIClient(baseURL: nowhere, session: none))
        #expect(model.isRead && model.shown == nil && model.failure == nil && !model.isBeforeReview)
        let server = ApplyStubServer()
        server.down.withLock { $0 = true }
        let (session, base) = StubURLProtocol.session { server.handle($0) }
        let unread = WallUpdateModel()
        await unread.load(wall, from: APIClient(baseURL: base, session: session))
        #expect(!unread.isRead && unread.failure != nil)
        server.down.withLock { $0 = false }
        await unread.load(wall, from: APIClient(baseURL: base, session: session))
        #expect(unread.shown != nil && unread.failure == nil)
    }

    @Test func theNextUpdateTakesThePlaceOfTheOneThatEnded() async {
        let runs = ["6b1b0c2e-1111-4a6f-9c11-00000000ab01", "6b1b0c2e-1111-4a6f-9c11-00000000ab02"]
        let asked = Mutex(0)
        let (session, base) = StubURLProtocol.session { _ in
            let turn = asked.withLock { $0 += 1; return $0 }
            return (200, Data(#"{"id":"\#(runs[turn - 1])","status":\#(turn == 1 ? 6 : 4)}"#.utf8))
        }
        let client = APIClient(baseURL: base, session: session)
        let model = WallUpdateModel()
        await model.load(wall, from: client)
        #expect(model.shown?.id == UUID(uuidString: runs[0]))
        await model.load(wall, from: client)
        #expect(model.shown?.id == UUID(uuidString: runs[1]) && model.shown?.waitsForReview == true)
    }

    @Test func aVisitorOfTheWallGetsTheWallInstead() {
        let boulder = WallRoute.boulder(wallId: wall, boulderId: UUID())
        for page in [WallRoute.wallUpdate(wall), .wallReports(wall)] {
            #expect(WallsTabRules.reachable([.wall(wall), page], visitedWalls: [wall]) == [.wall(wall)])
            #expect(WallsTabRules.reachable([.wall(wall), page], visitedWalls: []) == [.wall(wall), page])
            #expect(WallsTabRules.reachable([.wall(wall), page], visitedWalls: [UUID()]) == [.wall(wall), page])
        }
        #expect(WallsTabRules.reachable([.wall(wall), boulder], visitedWalls: [wall]) == [.wall(wall), boulder])
    }

    private func loaded(status: Int) async -> WallUpdateModel {
        let server = ApplyStubServer()
        server.status.withLock { $0 = status }
        let (session, base) = StubURLProtocol.session { server.handle($0) }
        let model = WallUpdateModel()
        await model.load(wall, from: APIClient(baseURL: base, session: session))
        return model
    }
}
