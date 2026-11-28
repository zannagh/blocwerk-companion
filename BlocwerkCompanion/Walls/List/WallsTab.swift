import SwiftUI

/// The Walls tab: My Walls, and the wall and boulder pages pushed from it, read from the active instance with its
/// device key. Signed out, it shows the sign-in card instead. Switching instance starts again from My Walls.
struct WallsTab: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var path: [WallRoute] = DebugLaunch.wallRoutes.isEmpty ? DebugLaunch.memberRoutes : DebugLaunch.wallRoutes

    var body: some View {
        Group {
            if let source {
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
            } else {
                BWPage {
                    BWPageTitle("My Walls")
                    SignInCard()
                }
                .bwTopBar()
            }
        }
        .onChange(of: instances.active) { path = [] }
        .onChange(of: auth.state.isSignedIn) { path = [] }
    }

    /// Captured fixtures in debug screenshots; else the active instance, once this iPhone is signed in there.
    private var source: (any WallDataSource)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureWallDataSource()
        }
        guard auth.state.isSignedIn, let client = instances.client else {
            return nil
        }
        return HTTPWallDataSource(client: client)
    }
}
