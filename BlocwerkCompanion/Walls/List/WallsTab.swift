import SwiftUI

/// The Walls tab: My Walls, and the wall and boulder pages pushed from it (back by the system's left-edge swipe), read from
/// the active instance with its device key. Signed out, it shows the instance's demo wall (`DemoWallReader`, read-only,
/// no key), while it is asked "Loading", when it cannot be asked a Retry, and for an instance without one the sign-in
/// card. Signed in with no wall yet, the demo is offered below the empty list. Switching instance starts again.
struct WallsTab: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(DemoWallReader.self) private var demoWall
    @Environment(\.scenePhase) private var phase
    @State private var path: [WallRoute] = DebugLaunch.wallRoutes.isEmpty ? DebugLaunch.memberRoutes : DebugLaunch.wallRoutes
    @State private var publicWall: PublicWall?
    /// The wall of the last public sheet, to forget its cache once the sheet has closed (the item is nil by then).
    @State private var closedPublicWall: UUID?
    /// Counts the closed public sheets, for the gym's sheet that waits for one.
    @State private var publicWallsClosed = 0
    @State private var live = WallLiveCenter()
    @State private var visits = VisitedWalls()
    @Environment(TabBarState.self) private var bar
    @Environment(JoinWallModel.self) private var joinWall
    @Environment(WallNavigator.self) private var navigator
    @Environment(TabResets.self) private var resets

    var body: some View {
        Group {
            if let source {
                stack(source)
            } else {
                SignedOutWallsView()
            }
        }
        .environment(\.openPublicWall) {
            publicWall = $0
            closedPublicWall = $0.id
        }
        .modifier(PublicGymSheet(wall: $publicWall, wallsClosed: publicWallsClosed))
        .sheet(item: $publicWall, onDismiss: forgetPublicWall) { wall in
            if let sample = DebugLaunch.sampleVisitorSource(wall.id) {
                PublicWallBrowser(source: sample)
            } else if PublicWallsAPI.offersSection(on: instances.active) {
                PublicWallBrowser(source: PublicWallDataSource(wallId: wall.id))
            }
        }
        .onChange(of: instances.active) {
            publicWall = nil
            path = []
            live = WallLiveCenter()
        }
        // The account and the key: a new sign-in has a new key, before the instance says whose it is.
        .onChange(of: auth.markReader, initial: true) {
            if let source {
                MarkQueues.signIn(auth.markReader, to: source)
            }
        }
        .onChange(of: phase) {
            if phase == .active, let source {
                markQueue(for: source).flush()
            }
            // Opened without a signal, the app does not know the account yet: asked again.
            if phase == .active, auth.state == .signedIn(nil) {
                Task { await auth.refreshAccount() }
            }
        }
        .onChange(of: auth.state.isSignedIn) { path = [] }
        // Signed out, the instance's demo wall is the list: asked on each start and after signing out.
        .task(id: DemoLoadKey(instance: instances.active, loads: loadsDemo)) {
            if loadsDemo, let active = instances.active {
                await demoWall.load(instance: active)
            }
        }
        // The bottom bar's Home item and the session page open a wall or a page here.
        .onChange(of: navigator.request) { openRequestedWall() }
        .onChange(of: navigator.pages) { openRequestedWall() }
        .onChange(of: resets.count(.walls)) { path = [] }
        // Known only after a link had opened its pages.
        .onChange(of: bar.visitedWalls) { _, visited in
            let reachable = WallsTabRules.reachable(path, visitedWalls: visited)
            if reachable != path {
                path = reachable
            }
        }
        .onChange(of: path, initial: true) { _, routes in
            navigator.shown = routes
        }
        // Browse opened the last boulder, and it is gone: the browser under it shows.
        .onChange(of: bar.lastBoulders.missed) { _, missed in
            if let missed {
                bar.lastBoulders.leftMissed()
                if path.last == missed, path.count > 1 {
                    path.removeLast()
                }
            }
        }
        .onChange(of: path) { _, routes in
            visits.keep(routes, sheet: publicWall?.id)
            WallsLeaveGuard.stackChanged(containsGuardedPage: routes.contains {
                switch $0 {
                case .holdEditor, .wallBorder: true
                default: false
                }
            })
        }
        .onAppear { openRequestedWall() }
    }

    private func forgetPublicWall() {
        publicWallsClosed += 1
        if let id = closedPublicWall {
            closedPublicWall = nil
            if !visits.isOpen(id) {
                PublicWallDataSource(wallId: id).clearCache()
            }
        }
    }

    private func stack(_ source: any WallDataSource) -> some View {
        // Read here, so that a page whose visit ended is drawn anew though the stack is the same.
        _ = visits.ended
        return NavigationStack(path: $path) {
            WallListView()
                .bwTopBar()
                .systemSwipeBack()
                .toolbarVisibility(.hidden, for: .navigationBar)
                .navigationDestination(for: WallRoute.self) { page($0, base: source) }
        }
        .modifier(WallSourceEnvironment(source: source, readerId: reader))
        .environment(\.openWall) { show([.wall($0)]) }
        .environment(\.showWallList) {
            path = []
            live.bumpList()
        }
        .environment(\.pushWallRoute) { path.append($0) }
        .environment(\.showWallRoutes) { routes in
            path = routes
            live.bumpList()
        }
        .joinInvites(joinWall, canJoin: WallsTabRules.offersInvites(source)) { wallId in
            WallsLeaveGuard.run { show([.wall(wallId)]) }
        }
        .environment(live)
        .environment(markQueue(for: source))
        .task(id: FollowKey(identity: source.cacheIdentity, isActive: phase == .active, isLoaded: true)) {
            await pollMine(source)
        }
    }

    /// Whether the demo is asked for now (`WallsTabRules.loadsDemo`).
    private var loadsDemo: Bool {
        WallsTabRules.loadsDemo(isSignedIn: auth.state.isSignedIn, keyRead: auth.keyReadFor == instances.active)
    }

    /// A pushed page, read through its own source: the demo's, a visitor's or the tab's.
    @ViewBuilder
    private func page(_ route: WallRoute, base: any WallDataSource) -> some View {
        let wallId = route.namedWallId
        let visit = visits.visit(of: wallId, marked: bar.visitedWalls)
        if let read = WallsTabRules.routeSource(
            route, base: base, demo: demoWall.wallSource, demoWallId: demoWall.demo?.wallId,
            visited: visit?.source, visitedWallId: visit == nil ? nil : wallId) {
            WallRouteScreen(route: route)
                // A visit that ends leaves nothing of the visitor's page.
                .id(visit.map { ObjectIdentifier($0) })
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if visit != nil, route.isWallPage, let wallId {
                        PublicWallFooter(wallId: wallId)
                    }
                }
                .toolbarVisibility(.hidden, for: .navigationBar)
                .systemSwipeBack()
                // With the back arrows gone, VoiceOver's escape (two-finger scrub) goes back.
                .accessibilityElement(children: .contain)
                .accessibilityAction(.escape) { path.removeLast() }
                .modifier(WallSourceEnvironment(source: read, readerId: visit == nil ? reader : nil))
                .environment(visit?.live ?? live)
                .environment(visit?.queue ?? markQueue(for: base))
        }
    }

    /// Replaces the stack. A wall the reader has become a member of opens as a member's again.
    private func show(_ routes: [WallRoute]) {
        for wallId in Set(routes.compactMap(\.namedWallId)).subtracting(bar.visitedWalls) {
            visits.end(wallId, sheet: publicWall?.id)
        }
        path = WallsTabRules.reachable(routes, visitedWalls: bar.visitedWalls)
        if let wallId = routes.first?.namedWallId {
            Task { await askAboutLink(to: wallId) }
        }
    }

    /// A link may lead to a public wall the reader only visits: known, its pages are read as a visitor's, who sees more
    /// of it than an account that is no member. One they have joined meanwhile turns into a member's.
    private func askAboutLink(to wallId: UUID) async {
        guard auth.state.isSignedIn, !DebugLaunch.usesWallFixtures, let client = instances.client else {
            return
        }
        let standing = await bar.askAboutLink(
            to: wallId, access: .home(on: instances), service: APIProfileService(client: client))
        if standing == .member {
            visits.end(wallId, sheet: publicWall?.id)
        }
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
        let queue = MarkQueues.queue(for: source, reader: auth.markReader)
        queue.onApplied = { [live] mark in live.received(.resync, for: mark.wallId) }
        return queue
    }

    /// The reader's own rows since the last time, each time the app comes to the foreground.
    private func pollMine(_ source: any WallDataSource) async {
        guard let feed = WallsTabRules.feedToPoll(source, isActive: phase == .active) else {
            return
        }
        await MineChangesPoll(feed: feed, partition: source.cacheIdentity).poll(into: live)
    }

    /// Captured fixtures in debug screenshots; else the active instance, once this iPhone is signed in there; else the
    /// demo wall, read with its share token and no account.
    private var source: (any WallDataSource)? {
        WallsTabRules.source(
            fixtures: DebugLaunch.usesWallFixtures
                ? FixtureWallDataSource(
                    bundle: DebugLaunch.fixtureBundle, savedAt: DebugLaunch.fixturesSavedAt, hidesWalls: DebugLaunch.hidesWalls)
                : nil,
            isSignedIn: auth.state.isSignedIn, client: instances.client, active: instances.active,
            demoInstance: demoWall.instance, demo: demoWall.wallSource)
    }

    /// Opens the wall or page the bottom bar asked for (also when this tab was created by that very tap).
    /// A page with unsaved changes asks first (a wall link, Home or the session page replacing the stack).
    private func openRequestedWall() {
        if let routes = navigator.request?.routes ?? navigator.pages {
            navigator.request = nil
            navigator.pages = nil
            // The tab is being shown for this request: ask once it is on screen.
            Task { @MainActor in
                WallsLeaveGuard.run {
                    navigator.opened()
                    show(routes)
                }
            }
        }
    }

    private struct DemoLoadKey: Equatable {
        let instance: URL?
        let loads: Bool
    }
}
