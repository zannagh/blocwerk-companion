import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct TabBarTests {
    private let home = UUID()
    private let live = UUID()

    private func session(on wall: UUID) -> ClimbingSession {
        ClimbingSession(id: UUID(), wallId: wall, startedAt: .now, endedAt: nil, wallName: "Wall")
    }

    @Test func theBarHasTheFourTabsAndNothingElseByDefault() {
        let bar = TabBarState()
        #expect(bar.items == [.tab(.walls), .tab(.activity), .tab(.tools), .tab(.profile)])
    }

    @Test func sessionTakesTheFirstTabsPlace() {
        let bar = TabBarState()
        bar.apply(home: home, session: session(on: live))
        #expect(bar.items == [.tab(.session), .home(wallId: home), .tab(.activity), .tab(.tools), .tab(.profile)])
        #expect(bar.items.map(\.title) == ["Session", "Home", "Activity", "Tools", "Profile"])
        #expect(bar.session?.wallId == live)
    }

    @Test func aSessionThatEndsAndAHomeWallThatIsClearedLeaveTheBar() {
        let bar = TabBarState()
        bar.apply(home: home, session: session(on: live))
        bar.apply(home: UUID?.none as UUID??, session: ClimbingSession?.none as ClimbingSession??)
        #expect(bar.items == [.tab(.walls), .tab(.activity), .tab(.tools), .tab(.profile)])
    }

    @Test func aReadThatFailedKeepsWhatWasShown() {
        let bar = TabBarState()
        bar.apply(home: home, session: session(on: live))
        bar.apply(home: UUID??.none, session: ClimbingSession??.none)
        #expect(bar.homeWallId == home)
        #expect(bar.session?.wallId == live)
    }

    /// The read itself: only an instance that answers "none" ends what is shown.
    @Test func anInstanceThatDoesNotAnswerIsNotOneWithoutASession() async {
        for (status, isGone) in [(503, false), (404, true)] {
            let (session, base) = StubURLProtocol.session { _ in (status, Data()) }
            let service = APIActivityService(client: APIClient(baseURL: base, session: session))
            let bar = TabBarState()
            bar.apply(home: home, session: self.session(on: live))
            bar.apply(home: UUID??.none, session: await TabBarState.liveSession(from: service))
            #expect((bar.session == nil) == isGone)
        }
    }

    @Test func resettingForAnotherAccountDropsBoth() {
        let bar = TabBarState()
        bar.apply(home: home, session: session(on: live))
        bar.reset()
        #expect(bar.items.count == 4)
    }

    @Test func onlyTheSessionItemIsLive() {
        #expect(BarItem.tab(.session).isLive)
        #expect(!BarItem.home(wallId: home).isLive)
        #expect(!BarItem.tab(.walls).isLive)
        #expect(Set([BarItem.tab(.walls), .home(wallId: home), .tab(.session)].map(\.id)).count == 3)
    }

    @Test func aWallRequestOpensTheOverviewOrAPage() {
        #expect(WallRequest(wallId: home).route == .wall(home))
        #expect(WallRequest(wallId: live, page: .boulders).route == .wallPage(wallId: live, page: .boulders))
        let navigator = WallNavigator()
        navigator.open(home)
        let first = navigator.request
        navigator.open(home)
        // A second tap on the same wall is a new request, so the Walls tab opens it again.
        #expect(navigator.request != first)
    }

    @Test func aWallPageHasTheWebsAddress() {
        let route = WallRoute.wallPage(wallId: live, page: .boulders)
        #expect(route.webPath == "/walls/\(WallPaths.id(live))?view=boulders")
    }
}
