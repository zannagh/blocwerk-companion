import SwiftUI

/// The Activity tab: the page and, pushed from it, an activity and the two training logs. Signed out, it shows the
/// sign-in card. Switching instance starts again from the page.
struct ActivityTab: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var path: [ActivityRoute] = DebugLaunch.activityRoutes
    @Environment(TabResets.self) private var resets

    var body: some View {
        Group {
            if let service {
                NavigationStack(path: $path) {
                    ActivityScreen()
                        .bwTopBar()
                        .toolbarVisibility(.hidden, for: .navigationBar)
                        .navigationDestination(for: ActivityRoute.self) { route in
                            ActivityRouteScreen(route: route)
                                .bwTopBar()
                                .toolbarVisibility(.hidden, for: .navigationBar)
                        }
                }
                .environment(\.activityService, service)
            } else {
                BWPage {
                    BWPageTitle("Activity")
                    SignInCard()
                }
                .bwTopBar()
            }
        }
        .onChange(of: resets.count(.activity)) { path = [] }
        .onChange(of: instances.active) { path = [] }
        .onChange(of: auth.state.isSignedIn) { path = [] }
    }

    private var service: (any ActivityService)? {
        if DebugLaunch.usesActivityFixtures {
            return FixtureActivityService(hasActiveSession: DebugLaunch.hasActivitySession)
        }
        guard auth.state.isSignedIn, let client = instances.client else {
            return nil
        }
        return APIActivityService(client: client)
    }
}
