import Testing
@testable import Blocwerk

/// Which tabs the system's tab view holds: at most five, else it adds a "More" list with a way back to it.
@MainActor
struct TabViewTabsTests {
    @Test func theFourPlainTabsAreAlwaysThere() {
        #expect(TabBarState().tabs(keeping: .walls) == [.walls, .activity, .tools, .profile])
    }

    @Test func aLiveSessionOrTheSelectedTabAddsOneAtTheEnd() {
        let bar = TabBarState()
        #expect(bar.tabs(keeping: .session).last == .session)
        #expect(bar.tabs(keeping: .logging).last == .logging)
        bar.session = DebugLaunch.sampleSession([])
        #expect(bar.tabs(keeping: .walls) == [.walls, .activity, .tools, .profile, .session])
    }
}
