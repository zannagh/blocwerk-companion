import SwiftUI

/// The Activity tab: the page and, pushed from it, an activity and the two training logs (back and forward by edge
/// swipes, as on the Walls tab). Signed out, it shows the sign-in card. Switching instance starts again from the page.
struct ActivityTab: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var path = WallsPath<ActivityRoute>(DebugLaunch.activityRoutes)
    @Environment(TabResets.self) private var resets

    var body: some View {
        Group {
            if let service {
                NavigationStack(path: Binding { path.routes } set: { path.move(to: $0) }) {
                    ActivityScreen()
                        .bwTopBar()
                        .background { SwipeBackProbe().frame(width: 0, height: 0).accessibilityHidden(true) }
                        .toolbarVisibility(.hidden, for: .navigationBar)
                        .navigationDestination(for: ActivityRoute.self) { route in
                            ActivityRouteScreen(route: route)
                                .bwTopBar()
                                .toolbarVisibility(.hidden, for: .navigationBar)
                                // With the back arrows gone, VoiceOver's escape (two-finger scrub) goes back.
                                .accessibilityElement(children: .contain)
                                .accessibilityAction(.escape) { path.move(to: Array(path.routes.dropLast())) }
                        }
                }
                .overlay {
                    ForwardSwipe(next: path.forward.next) { ActivityRouteScreen(route: $0).bwTopBar() } go: {
                        path.move(to: path.routes + [$0])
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
        .onChange(of: resets.count(.activity)) { path.reset() }
        .onChange(of: instances.active) { path.reset() }
        .onChange(of: auth.state.isSignedIn) { path.reset() }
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
