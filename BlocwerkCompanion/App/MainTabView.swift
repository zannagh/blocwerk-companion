import SwiftUI

struct MainTabView: View {
    /// The tab shown first. The web app opens on Walls; that page is still web-only here, so the
    /// app opens on Tools, where the native features are.
    @State private var selection = DebugLaunch.tab ?? .tools
    @State private var bar = TabBarState()
    @State private var navigator = WallNavigator()
    @Environment(JoinWallModel.self) private var joinWall
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 0) {
            // The system's tab view keeps each screen alive; its own bar is replaced below.
            TabView(selection: $selection) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    Tab(value: tab) {
                        tab.screen
                            .toolbarVisibility(.hidden, for: .tabBar)
                    }
                }
            }
            BWTabBar(items: bar.items, selection: selection, select: choose)
        }
        .environment(navigator)
        // An invite link opened in the app: the Walls tab asks whether to join.
        .onChange(of: joinWall.pending) { _, pending in
            if pending != nil {
                selection = .walls
            }
        }
        .task(id: RefreshKey(instance: instances.active, signedIn: auth.state.isSignedIn, tab: selection, phase: scenePhase)) {
            await bar.refresh(instances: instances, signedIn: auth.state.isSignedIn)
        }
        .onChange(of: instances.active) { bar.reset() }
        .onReceive(NotificationCenter.default.publisher(for: .climbingSessionChanged)) { _ in
            Task { await bar.refresh(instances: instances, signedIn: auth.state.isSignedIn) }
        }
    }

    /// A tab selects it; Home and Session open their wall on the Walls tab.
    private func choose(_ item: BarItem) {
        switch item {
        case .tab(let tab):
            selection = tab
        case .home(let wallId):
            selection = .walls
            navigator.open(wallId)
        case .session(let wallId):
            selection = .walls
            navigator.open(wallId, page: .boulders)
        }
    }

    /// What a read of the bar's state depends on: another instance or account, another tab, the app coming back.
    private struct RefreshKey: Hashable {
        let instance: URL?
        let signedIn: Bool
        let tab: AppTab
        let phase: ScenePhase
    }
}
