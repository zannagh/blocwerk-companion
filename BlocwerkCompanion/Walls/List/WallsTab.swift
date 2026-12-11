import SwiftUI

/// The Walls tab: My Walls, and the wall and boulder pages pushed from it (back by the system's left-edge swipe), read from
/// the active instance with its device key. Signed out, it shows the instance's demo wall once one was found
/// (`DemoWallReader`, read-only, no key), else the sign-in card. Switching instance starts again from My Walls.
struct WallsTab: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(DemoWallReader.self) private var demoWall
    @Environment(\.scenePhase) private var phase
    @State private var path: [WallRoute] = DebugLaunch.wallRoutes.isEmpty ? DebugLaunch.memberRoutes : DebugLaunch.wallRoutes
    @State private var live = WallLiveCenter()
    @Environment(JoinWallModel.self) private var joinWall
    @Environment(WallNavigator.self) private var navigator
    @Environment(TabResets.self) private var resets

    var body: some View {
        Group {
            if let source {
                NavigationStack(path: $path) {
                    WallListView()
                        .bwTopBar()
                        .systemSwipeBack()
                        .toolbarVisibility(.hidden, for: .navigationBar)
                        .navigationDestination(for: WallRoute.self) { route in
                            WallRouteScreen(route: route)
                                .toolbarVisibility(.hidden, for: .navigationBar)
                                .systemSwipeBack()
                                // With the back arrows gone, VoiceOver's escape (two-finger scrub) goes back.
                                .accessibilityElement(children: .contain)
                                .accessibilityAction(.escape) { path.removeLast() }
                        }
                }
                .environment(\.wallDataSource, source)
                .environment(\.openWall) { path = [.wall($0)] }
                .environment(\.showWallList) {
                    path = []
                    live.bumpList()
                }
                .environment(\.showWallRoutes) { routes in
                    path = routes
                    live.bumpList()
                }
                .environment(\.wallAdmin, WallAdmins.service(for: source, readerId: reader))
                .joinInvites(joinWall) { wallId in WallsLeaveGuard.run { path = [.wall(wallId)] } }
                .environment(live)
                .environment(markQueue(for: source))
                .task(id: FollowKey(identity: source.cacheIdentity, isActive: phase == .active, isLoaded: true)) {
                    await pollMine(source)
                }
            } else {
                BWPage {
                    BWPageTitle("My Walls")
                    SignInCard()
                }
                .bwTopBar()
            }
        }
        .onChange(of: instances.active) {
            path = []
            live = WallLiveCenter()
        }
        .onChange(of: reader, initial: true) {
            if let source {
                markQueue(for: source).reader = reader
            }
        }
        .onChange(of: phase) {
            if phase == .active, let source {
                markQueue(for: source).flush()
            }
        }
        .onChange(of: auth.state.isSignedIn) { path = [] }
        // The bottom bar's Home item and the session page open a wall here.
        .onChange(of: navigator.request) { openRequestedWall() }
        .onChange(of: resets.count(.walls)) { path = [] }
        .onChange(of: path) { _, routes in
            WallsLeaveGuard.stackChanged(containsGuardedPage: routes.contains { if case .holdEditor = $0 { true } else { false } })
        }
        .onAppear { openRequestedWall() }
    }

    /// The signed-in account, whose writes the queue sends.
    private var reader: UUID? {
        if case .signedIn(let account?) = auth.state {
            return account.id
        }
        return nil
    }

    /// The mark queue of the source's instance; a write it applied reloads its wall.
    private func markQueue(for source: any WallDataSource) -> MarkQueue {
        let queue = MarkQueues.queue(for: source)
        queue.onApplied = { [live] mark in live.received(.resync, for: mark.wallId) }
        return queue
    }

    /// The reader's own rows since the last time, each time the app comes to the foreground.
    private func pollMine(_ source: any WallDataSource) async {
        guard phase == .active, !source.isReadOnly, let feed = source as? any WallFeedSource else {
            return
        }
        await MineChangesPoll(feed: feed, partition: source.cacheIdentity).poll(into: live)
    }

    /// Captured fixtures in debug screenshots; else the active instance, once this iPhone is signed in there; else the
    /// demo wall, read with its share token and no account.
    private var source: (any WallDataSource)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureWallDataSource(bundle: DebugLaunch.fixtureBundle, savedAt: DebugLaunch.fixturesSavedAt)
        }
        guard auth.state.isSignedIn, let client = instances.client else {
            // The demo of the instance in use; another instance's waits until it is asked there.
            return instances.active == nil || demoWall.instance == instances.active ? demoWall.source : nil
        }
        return HTTPWallDataSource(client: client)
    }

    /// Opens the wall the bottom bar asked for (also when this tab was created by that very tap).
    /// A page with unsaved changes asks first (a wall link, Home or the session page replacing the stack).
    private func openRequestedWall() {
        if let request = navigator.request {
            navigator.request = nil
            // The tab is being shown for this request: ask once it is on screen.
            Task { @MainActor in WallsLeaveGuard.run { path = request.routes } }
        }
    }
}
