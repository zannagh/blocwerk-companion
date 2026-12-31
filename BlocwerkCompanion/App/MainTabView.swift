import SwiftUI

struct MainTabView: View {
    /// The tab shown first: Walls, as on the web app (signed out, the instance's demo wall).
    @State private var selection = DebugLaunch.tab ?? .walls
    /// Home is what opened the Walls tab.
    @State private var openedByHome = false
    @State private var bar = TabBarState()
    @State private var navigator = WallNavigator()
    @State private var resets = TabResets()
    @State private var profileNavigator = ProfileNavigator()
    @State private var attention = AttentionBadge()
    /// A session just ended here, whose attempts "Save to Health" asks for.
    @State private var asksAttempts: HealthEndedSession?
    /// The bar can be folded away to give the page the whole screen, and stays so (as the web remembers it).
    @AppStorage("tabBarCollapsed") private var isCollapsed = false
    @Environment(JoinWallModel.self) private var joinWall
    @Environment(AppLinkModel.self) private var appLinks
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.healthSaver) private var saver

    var body: some View {
        VStack(spacing: 0) {
            // The system's tab view keeps each screen alive; its own bar is replaced below.
            TabView(selection: $selection) {
                ForEach(bar.tabs(keeping: selection), id: \.self) { tab in
                    Tab(value: tab) {
                        tab.screen
                            .toolbarVisibility(.hidden, for: .tabBar)
                    }
                }
            }
            .syncStatusPill { choose(.tab(.profile)) }
            if bar.isHidden {
                EmptyView()
            } else if isCollapsed {
                showBarButton
            } else {
                BWTabBar(items: items, isSelected: isSelected, select: choose) {
                    withAnimation(.easeOut(duration: 0.2)) { isCollapsed = true }
                }
            }
        }
        .modifier(GradeScaleReader(
            instance: SessionServices.service(for: instances)?.cacheIdentity, isSignedIn: auth.state.isSignedIn))
        .environment(navigator)
        .environment(resets)
        .environment(profileNavigator)
        .environment(attention)
        .environment(\.openWallPages) { pages in
            showWalls()
            navigator.pages = pages
        }
        .environment(\.openPublicSharing) {
            profileNavigator.showsPublicSharing = true
            choose(.tab(.profile))
        }
        .environment(bar)
        // Blocwerk in the top bar and "All walls": back to the wall list, after the question for unsaved changes.
        .environment(\.goToWalls) {
            WallsLeaveGuard.showWallsThenRun(showWalls) { resets.reset(.walls) }
        }
        .environment(\.openSession) { Task { await openSession() } }
        .environment(\.openGyms) { openGyms() }
        // "Sign in to …" on a read-only wall: the sign-in is on Profile.
        .environment(\.openSignIn) { choose(.tab(.profile)) }
        .welcomeCover { choose(.tab(.profile)) }
        .environment(\.endSession) { id in
            await bar.finish(shown: id, with: SessionServices.service(for: instances), refresh: refresh)
        }
        .environment(\.openOnWalls) { request in
            showWalls()
            navigator.request = request
        }
        .environment(\.openGym) { id in
            showWalls()
            navigator.pages = [.gym(id)]
        }
        // The attempts are asked in the rating sheet when there is one, else on their own; closing it skips them.
        .sheet(item: Binding(get: { bar.finished }, set: { finished in
            bar.finished = finished
            if finished == nil {
                asksAttempts = nil
            }
        })) { finish in
            SessionEndSheet(finish: finish, service: SessionServices.service(for: instances), attempts: asksAttempts) {
                asksAttempts = nil
            }
        }
        .sheet(item: Binding(get: { bar.finished == nil ? asksAttempts : nil }, set: { asksAttempts = $0 })) { ended in
            HealthAttemptsSheet(ended: ended)
        }
        .onReceive(NotificationCenter.default.publisher(for: .climbingSessionEnded)) { note in
            if let ended = note.object as? HealthEndedSession, let service = APIHealthService.current(instances, auth),
               saver.mayWrite(ended, service) {
                asksAttempts = ended
            }
        }
        // A wall or boulder link opened in the app.
        .onChange(of: appLinks.wallRequest, initial: true) { _, request in
            if let request {
                appLinks.wallRequest = nil
                showWalls()
                navigator.request = request
            }
        }
        // The same for a page that is not the wall's own or a boulder's.
        .onChange(of: appLinks.pages, initial: true) { _, pages in
            if let pages {
                appLinks.pages = nil
                showWalls()
                navigator.pages = pages
            }
        }
        // Signed out, a linked gym opens as a visitor's sheet on the Walls tab.
        .onChange(of: appLinks.gymVisit, initial: true) { _, gym in
            if let gym {
                appLinks.gymVisit = nil
                showWalls()
                navigator.publicGym = gym
            }
        }
        // An invite link opened in the app: the Walls tab asks whether to join.
        .onChange(of: joinWall.pending) { _, pending in
            if pending != nil {
                showWalls()
            }
        }
        .task(id: RefreshKey(instance: instances.active, signedIn: auth.state.isSignedIn, account: accountId, tab: selection, phase: scenePhase)) {
            await keepFresh()
        }
        .onChange(of: instances.active) { bar.reset() }
        .onChange(of: bar.logging.session) { _, open in
            // Finished here or elsewhere: the tab goes, and Activity shows what was logged.
            if open == nil, selection == .logging {
                selection = .activity
            }
        }
        .onChange(of: bar.session) { _, session in
            // Ended here, elsewhere or by the instance: Home has its place again, and the Walls tab shows.
            if session == nil, selection == .session {
                selection = .walls
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .wallJoined)) { note in
            if let wallId = note.object as? UUID {
                bar.joined(wallId)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .climbingSessionChanged)) { _ in
            Task { await refresh() }
        }
    }

    private var items: [BarItem] {
        bar.items(signedIn: auth.state.isSignedIn)
    }

    private func isSelected(_ item: BarItem) -> Bool {
        item.isSelected(tab: selection, openedByHome: openedByHome, in: items)
    }

    /// A tab selects it; Home opens its wall on the Walls tab. The Walls tab tapped again clears its stack, after asking
    /// where a page there has unsaved changes.
    private func choose(_ item: BarItem) {
        // The Walls tab tapped again clears its stack, and Home replaces it: the Walls tab shows first, so the question of
        // a page with unsaved changes there is on screen, and Home is highlighted only once the user agreed.
        if (selection == .walls && item == .tab(.walls)) || item == .home {
            WallsLeaveGuard.showWallsThenRun(showWalls) { select(item) }
        } else {
            select(item)
        }
    }

    /// The Walls tab as it is, nothing highlighted over it.
    private func showWalls() {
        openedByHome = false
        selection = .walls
    }

    private func select(_ item: BarItem) {
        switch item {
        case .tab(.walls) where SessionPlace(bar.session) != nil:
            browseInSession()
        case .tab(let tab):
            // The tab already shown: back to its first page.
            if tab == selection || (tab == .walls && openedByHome) {
                resets.reset(tab)
            }
            openedByHome = false
            selection = tab
        case .home:
            openedByHome = true
            selection = .walls
            // Without a home to open, the page that asks for one (or says that it could not be read).
            switch bar.homePlace {
            case .wall(let id): navigator.open(id)
            case .gym(let id): navigator.pages = [.gym(id)]
            case nil: navigator.pages = [.chooseHome]
            }
        }
    }

    /// Browse during a session: the last boulder looked at where the session is, tapped again that place's browser.
    private func browseInSession() {
        guard let place = SessionPlace(bar.session) else {
            return
        }
        let last = bar.lastBoulders.route(in: place)
        let step = SessionBrowse.step(in: place, isShown: selection == .walls, pages: navigator.shown, last: last)
        showWalls()
        if case .open(let pages) = step {
            if let last, pages.last == last {
                bar.lastBoulders.opens(last)
            }
            navigator.pages = pages
        }
    }

    /// The Walls tab's first page with the gyms shown, after the question for unsaved changes.
    private func openGyms() {
        WallsLeaveGuard.showWallsThenRun(showWalls) {
            resets.reset(.walls)
            navigator.wantsGyms = true
        }
    }

    /// A session just started, or one another screen knows of: read first, so the page has it.
    private func openSession() async {
        if bar.session == nil {
            await refresh()
        }
        if bar.session != nil {
            choose(.tab(.session))
        }
    }

    private func refresh() async {
        await bar.refresh(instances: instances, signedIn: auth.state.isSignedIn, accountId: accountId)
    }

    private var accountId: UUID? {
        if case .signedIn(let account?) = auth.state {
            return account.id
        }
        return nil
    }

    /// Reads now, and while a session is live on screen every minute, so one ended elsewhere goes away.
    private func keepFresh() async {
        // Another instance or account: its predecessor's count goes before anything is waited for.
        attention.follow(AttentionServices.owner(instances: instances, auth: auth))
        await refresh()
        await refreshAttention()
        while scenePhase == .active, (try? await Task.sleep(for: .seconds(60))) != nil {
            if bar.session != nil {
                await refresh()
            }
            await refreshAttention()
        }
    }

    /// The count on Profile, for a signed-in person only.
    private func refreshAttention() async {
        let owner = AttentionServices.owner(instances: instances, auth: auth)
        await attention.refresh(AttentionServices.current(instances: instances), owner: owner)
    }

    /// What a read of the bar's state depends on: another instance or account, another tab, the app coming back.
    private struct RefreshKey: Hashable {
        let instance: URL?
        let signedIn: Bool
        let account: UUID?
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
