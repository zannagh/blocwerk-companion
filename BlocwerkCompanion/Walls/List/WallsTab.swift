import SwiftUI

/// The Walls tab: My Walls, and the wall and boulder pages pushed from it (back and forward by edge swipes), read from
/// the active instance with its device key. Signed out, it shows the sign-in card instead. Switching instance starts again from My Walls.
struct WallsTab: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.scenePhase) private var phase
    @State private var path = WallsPath<WallRoute>(
        DebugLaunch.wallRoutes.isEmpty ? DebugLaunch.memberRoutes : DebugLaunch.wallRoutes)
    @State private var live = WallLiveCenter()
    @Environment(JoinWallModel.self) private var joinWall
    @Environment(WallNavigator.self) private var navigator
    @Environment(TabResets.self) private var resets

    var body: some View {
        Group {
            if let source {
                NavigationStack(path: Binding { path.routes } set: { path.move(to: $0) }) {
                    WallListView()
                        .bwTopBar()
                        .background { SwipeBackProbe(stack: EdgeBackSteps.walls).frame(width: 0, height: 0).accessibilityHidden(true) }
                        .toolbarVisibility(.hidden, for: .navigationBar)
                        .navigationDestination(for: WallRoute.self) { route in
                            WallRouteScreen(route: route)
                                .toolbarVisibility(.hidden, for: .navigationBar)
                                // With the back arrows gone, VoiceOver's escape (two-finger scrub) goes back.
                                .accessibilityElement(children: .contain)
                                .accessibilityAction(.escape) { path.move(to: Array(path.routes.dropLast())) }
                        }
                }
                .overlay {
                    ForwardSwipe(next: path.forward.next) { WallRouteScreen(route: $0) } go: { path.move(to: path.routes + [$0]) }
                }
                .environment(\.wallDataSource, source)
                .environment(\.openWall) { path.reset(to: [.wall($0)]) }
                .environment(\.showWallList) {
                    path.reset()
                    live.bumpList()
                }
                .environment(\.wallAdmin, WallAdmins.service(for: source, readerId: reader))
                .joinInvites(joinWall) { path.reset(to: [.wall($0)]) }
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
            path.reset()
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
        .onChange(of: auth.state.isSignedIn) { path.reset() }
        // The bottom bar's Home item and the session page open a wall here.
        .onChange(of: navigator.request) { openRequestedWall() }
        .onChange(of: resets.count(.walls)) { path.reset() }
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
        guard phase == .active, let feed = source as? any WallFeedSource else {
            return
        }
        await MineChangesPoll(feed: feed, partition: source.cacheIdentity).poll(into: live)
    }

    /// Captured fixtures in debug screenshots; else the active instance, once this iPhone is signed in there.
    private var source: (any WallDataSource)? {
        if DebugLaunch.usesWallFixtures {
            return FixtureWallDataSource(bundle: DebugLaunch.fixtureBundle, savedAt: DebugLaunch.fixturesSavedAt)
        }
        guard auth.state.isSignedIn, let client = instances.client else {
            return nil
        }
        return HTTPWallDataSource(client: client)
    }

    /// Opens the wall the bottom bar asked for (also when this tab was created by that very tap).
    private func openRequestedWall() {
        if let request = navigator.request {
            path.reset(to: request.routes)
            navigator.request = nil
        }
    }
}
