import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct TabBarTests {
    private let home = UUID()
    private let live = UUID()

    @Test func theBarHasTheFourTabsAndNothingElseByDefault() {
        let bar = TabBarState()
        #expect(bar.items == [.tab(.walls), .tab(.activity), .tab(.tools), .tab(.profile)])
    }

    @Test func homeAndSessionJoinInTheWebsOrder() {
        let bar = TabBarState()
        bar.apply(home: home, session: live)
        #expect(bar.items == [.tab(.walls), .home(wallId: home), .session(wallId: live), .tab(.activity), .tab(.tools), .tab(.profile)])
        #expect(bar.items.map(\.title) == ["Walls", "Home", "Session", "Activity", "Tools", "Profile"])
    }

    @Test func aSessionThatEndsAndAHomeWallThatIsClearedLeaveTheBar() {
        let bar = TabBarState()
        bar.apply(home: home, session: live)
        bar.apply(home: UUID?.none as UUID??, session: UUID?.none as UUID??)
        #expect(bar.items.count == 4)
    }

    @Test func aReadThatFailedKeepsWhatWasShown() {
        let bar = TabBarState()
        bar.apply(home: home, session: live)
        bar.apply(home: UUID??.none, session: UUID??.none)
        #expect(bar.homeWallId == home)
        #expect(bar.sessionWallId == live)
    }

    @Test func resettingForAnotherAccountDropsBoth() {
        let bar = TabBarState()
        bar.apply(home: home, session: live)
        bar.reset()
        #expect(bar.items.count == 4)
    }

    @Test func onlyTheSessionItemIsLive() {
        #expect(BarItem.session(wallId: live).isLive)
        #expect(!BarItem.home(wallId: home).isLive)
        #expect(!BarItem.tab(.walls).isLive)
        #expect(Set([BarItem.tab(.walls), .home(wallId: home), .session(wallId: live)].map(\.id)).count == 3)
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
