import SwiftUI

struct MainTabView: View {
    /// The tab shown first. The web app opens on Walls; that page is still web-only here, so the
    /// app opens on Tools, where the native features are.
    @State private var selection = DebugLaunch.tab ?? .tools
    /// Home or Session while it is the one that opened the Walls tab; plain Walls otherwise.
    @State private var opened: BarItem? = DebugLaunch.tabSamples?.contains("opened") == true
        ? .session(wallId: DebugLaunch.sampleWallId) : nil
    @State private var bar = TabBarState()
    @State private var navigator = WallNavigator()
    @State private var resets = TabResets()
    /// The bar can be folded away to give the page the whole screen, and stays so (as the web remembers it).
    @AppStorage("tabBarCollapsed") private var isCollapsed = false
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
            .syncStatusPill { choose(.tab(.profile)) }
            if let session = bar.session, selection == .walls, opened?.isLive == true {
                SessionBar(session: session, isEnding: bar.isEnding, error: bar.endError, showActivity: { choose(.tab(.activity)) }) {
                    Task { await bar.endSession(instances: instances) }
                }
            }
            if isCollapsed {
                showBarButton
            } else {
                BWTabBar(items: bar.items, isSelected: isSelected, select: choose) {
                    withAnimation(.easeOut(duration: 0.2)) { isCollapsed = true }
                }
            }
        }
        .environment(navigator)
        .environment(resets)
        .environment(\.goToWalls) {
            resets.reset(.walls)
            choose(.tab(.walls))
        }
        .environment(\.openSession) { choose(.session(wallId: $0)) }
        // An invite link opened in the app: the Walls tab asks whether to join.
        .onChange(of: joinWall.pending) { _, pending in
            if pending != nil {
                opened = nil
                selection = .walls
            }
        }
        .task(id: RefreshKey(instance: instances.active, signedIn: auth.state.isSignedIn, tab: selection, phase: scenePhase)) {
            await bar.refresh(instances: instances, signedIn: auth.state.isSignedIn)
        }
        .onChange(of: instances.active) { bar.reset() }
        .onChange(of: bar.session) { _, session in
            if session == nil, opened?.isLive == true {
                opened = nil
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .climbingSessionChanged)) { _ in
            Task { await bar.refresh(instances: instances, signedIn: auth.state.isSignedIn) }
        }
    }

    /// Walls is selected unless Home or Session opened it.
    private func isSelected(_ item: BarItem) -> Bool {
        switch item {
        case .tab(let tab): tab == selection && (tab != .walls || opened == nil)
        case .home, .session: selection == .walls && opened == item
        }
    }

    /// A tab selects it; Home and Session open their wall on the Walls tab.
    private func choose(_ item: BarItem) {
        switch item {
        case .tab(let tab):
            // The tab already shown: back to its first page.
            if tab == selection || (tab == .walls && opened != nil) {
                resets.reset(tab)
            }
            opened = nil
            selection = tab
        case .home(let wallId):
            opened = item
            selection = .walls
            navigator.open(wallId)
        case .session(let wallId):
            opened = item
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

    /// A small tab at the screen's bottom edge that brings the bar back.
    private var showBarButton: some View {
        Button {
            withAnimation(.easeOut(duration: 0.2)) { isCollapsed = false }
        } label: {
            Image(systemName: "chevron.up")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.bwTextSecondary)
                .frame(width: 56, height: 28)
                .background(.bwNavBg, in: .capsule)
                .overlay { Capsule().strokeBorder(.bwNavBorder) }
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(Color.bwBg.ignoresSafeArea(edges: .bottom))
        .accessibilityLabel("Show navigation bar")
    }
}
