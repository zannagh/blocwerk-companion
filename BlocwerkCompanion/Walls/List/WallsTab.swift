import SwiftUI

/// The Walls tab: My Walls, and the wall and boulder pages pushed from it.
struct WallsTab: View {
    @Environment(AppSettings.self) private var settings
    @State private var path: [WallRoute] = DebugLaunch.wallRoutes

    var body: some View {
        NavigationStack(path: $path) {
            WallListView()
                .bwTopBar()
                .toolbarVisibility(.hidden, for: .navigationBar)
                .navigationDestination(for: WallRoute.self) { route in
                    WallRouteScreen(route: route)
                        .toolbarVisibility(.hidden, for: .navigationBar)
                }
        }
        .environment(\.wallDataSource, source)
    }

    /// Captured fixtures in debug screenshots, else the configured instance.
    private var source: (any WallDataSource)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureWallDataSource()
        }
        return settings.instanceURL.map { HTTPWallDataSource(baseURL: $0) }
    }
}
