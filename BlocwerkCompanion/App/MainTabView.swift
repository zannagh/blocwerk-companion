import SwiftUI

struct MainTabView: View {
    /// The tab shown first. The web app opens on Walls; that page is still web-only here, so the
    /// app opens on Tools, where the native features are.
    @State private var selection = DebugLaunch.tab ?? .tools
    @Environment(JoinWallModel.self) private var joinWall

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
            BWTabBar(selection: $selection)
        }
        // An invite link opened in the app: the Walls tab asks whether to join.
        .onChange(of: joinWall.pendingToken) { _, token in
            if token != nil {
                selection = .walls
            }
        }
    }
}
