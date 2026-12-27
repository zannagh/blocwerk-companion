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

    private let signedIn: [BarItem] = [.tab(.walls), .tab(.activity), .home, .tab(.tools), .tab(.profile)]
    private let inSession: [BarItem] = [.tab(.walls), .tab(.activity), .tab(.session), .tab(.tools), .tab(.profile)]

    @Test func homeIsAlwaysThereWithOrWithoutAHomeWall() {
        let bar = TabBarState()
        #expect(bar.items(signedIn: true) == signedIn)
        bar.apply(home: home, session: nil)
        #expect(bar.items(signedIn: true) == signedIn)
        #expect(bar.items(signedIn: true).map(\.title) == ["Browse", "Activity", "Home", "Tools", "Profile"])
        bar.apply(home: UUID?.none as UUID??, session: nil)
        #expect(bar.items(signedIn: true) == signedIn)
    }

    @Test func sessionTakesHomesPlaceWithOrWithoutAHomeWall() {
        for wall in [home, nil] {
            let bar = TabBarState()
            bar.apply(home: .some(wall), session: session(on: live))
            #expect(bar.items(signedIn: true) == inSession)
            #expect(bar.session?.wallId == live)
        }
    }

    @Test func signedOutThereIsNoHome() {
        #expect(TabBarState().items(signedIn: false) == [.tab(.walls), .tab(.activity), .tab(.tools), .tab(.profile)])
    }

    @Test func aHomeWallNotReadIsNotNone() {
        let bar = TabBarState()
        #expect(bar.home == nil)
        bar.apply(home: UUID?.none as UUID??, session: nil)
        #expect(bar.home == .some(nil))
        bar.homeSaved(home)
        #expect(bar.homeWallId == home)
        bar.reset()
        #expect(bar.home == nil)
    }

    @Test func aSessionThatEndsGivesHomeItsPlaceBack() {
        let bar = TabBarState()
        bar.apply(home: home, session: session(on: live))
        bar.apply(home: nil, session: ClimbingSession?.none as ClimbingSession??)
        #expect(bar.items(signedIn: true) == signedIn)
    }

    @Test func exactlyOneItemIsHighlightedInEveryState() {
        for items in [signedIn, inSession, TabBarState().items(signedIn: false)] {
            for tab in AppTab.allCases where ![.session, .logging].contains(tab) || items.contains(.tab(tab)) {
                for openedByHome in [false, true] {
                    let lit = items.filter { $0.isSelected(tab: tab, openedByHome: openedByHome, in: items) }
                    let isHome = tab == .walls && openedByHome && items.contains(.home)
                    #expect(lit == [isHome ? .home : .tab(tab)])
                }
            }
        }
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
        #expect(bar.home == nil && bar.session == nil)
    }

    @Test func onlyTheSessionItemIsLive() {
        #expect(BarItem.tab(.session).isLive)
        #expect(!BarItem.home.isLive)
        #expect(!BarItem.tab(.walls).isLive)
        #expect(Set([BarItem.tab(.walls), .home, .tab(.session)].map(\.id)).count == 3)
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
