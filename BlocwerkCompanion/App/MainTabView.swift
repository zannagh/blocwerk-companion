import SwiftUI

struct MainTabView: View {
    @State private var selection = AppTab.initial

    var body: some View {
        VStack(spacing: 0) {
            // The system's tab view keeps each screen alive; its own bar is replaced below.
            TabView(selection: $selection) {
                ForEach(AppTab.visible, id: \.self) { tab in
                    Tab(value: tab) {
                        screen(for: tab)
                            .toolbarVisibility(.hidden, for: .tabBar)
                    }
                }
            }
            BWTabBar(selection: $selection)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    @ViewBuilder
    private func screen(for tab: AppTab) -> some View {
        switch tab {
        case .capture: CaptureScreen(isSelected: selection == .capture)
        case .scans: PackageListView()
        case .settings: SettingsView()
        case .walls, .activity: EmptyView()
        }
    }
}
