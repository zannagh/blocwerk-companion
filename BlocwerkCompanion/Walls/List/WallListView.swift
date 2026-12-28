import SwiftUI

/// My Walls: "+ New Wall", the reader's walls as cards, then what this iPhone saved for offline, and the invite box.
/// With no wall yet, the instance's demo wall is offered below; it goes (with its files) with the first wall of one's
/// own. Signed out, the demo is the list, under the hint to sign in. Signed in to an instance with gyms, a switch leads to them.
struct WallListView: View {
    @Environment(\.wallDataSource) private var source
    @Environment(WallLiveCenter.self) private var live
    @Environment(MarkQueue.self) private var queue
    @State private var model = WallListModel()
    @State private var gyms = GymListModel()
    @State private var wantsGyms = false
    @State private var notice = PublicWallNoticeModel()
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallGates) private var gates
    @Environment(DemoWallReader.self) private var demoWall
    @Environment(InstanceStore.self) private var instances
    @Environment(WallNavigator.self) private var navigator

    var body: some View {
        BWPage {
            if gates.isReadOnly {
                SignInBanner()
            }
            title
            if let shown = notice.notice(for: accountOwner) {
                PublicWallNoticeCard(notice: shown, model: notice, owner: accountOwner)
            }
            if gyms.isOffered {
                GymSwitch(showsGyms: $wantsGyms)
            }
            if showsGyms {
                GymListSection(model: gyms, service: gymService, owner: accountOwner)
            } else {
                walls
            }
        }
        .refreshable {
            if showsGyms {
                await gyms.load(from: gymService, owner: accountOwner)
            } else {
                await model.load(from: source)
            }
            // Last: a slow notice must not hold back the walls.
            await loadNotice()
        }
        .task(id: [gymService?.cacheIdentity, accountOwner, gyms.name, gyms.town]) {
            await gyms.load(from: gymService, owner: accountOwner)
        }
        .task(id: ReloadKey(identity: source?.cacheIdentity, revision: live.listRevision)) {
            await model.load(from: source)
        }
        .task(id: model.state) { await switchDemo() }
        .task(id: accountOwner) { await loadNotice() }
        // "All gyms" elsewhere in the app; also when this tab was created by that very tap.
        .onChange(of: navigator.wantsGyms, initial: true) {
            if navigator.wantsGyms {
                (wantsGyms, navigator.wantsGyms) = (true, false)
            }
        }
    }

    /// The instance and key the notice and the gyms are read with; nil signed out.
    private var accountOwner: String? {
        if DebugLaunch.usesProfileFixtures {
            return "fixture"
        }
        guard !gates.isReadOnly, auth.state.isSignedIn, let client = instances.client else {
            return nil
        }
        return "\(client.baseURL.absoluteString) \(auth.panelPhotoOwner.keyTag)"
    }

    private func loadNotice() async {
        await notice.load(from: PublicWallNoticeServices.current(instances: instances), owner: accountOwner)
    }

    private var showsGyms: Bool {
        wantsGyms && gyms.isOffered
    }

    /// Gyms are read with the account's key.
    private var gymService: (any GymService)? {
        gates.isReadOnly ? nil : GymServices.service(for: instances)
    }

    private var title: some View {
        BWPageTitle(title: showsGyms ? "Gyms" : gates.isReadOnly ? "Walls" : "Home walls") {
            if showsGyms {
                SuggestGymButton()
            } else if gates.offersNewWall {
                NavigationLink(value: WallRoute.createWall) {
                    Label("New Wall", systemImage: "plus")
                }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        }
    }

    @ViewBuilder
    private var walls: some View {
        if !gates.isReadOnly {
            UnclearWritesCard(queue: queue)
        }
        content
        if gates.offersJoinCard {
            JoinWallCard()
        }
        if WallsTabRules.demoSwitch(isReadOnly: gates.isReadOnly, list: model.state) == .offer {
            DemoWallOffer()
        }
        PublicWallsSection()
        if gates.isReadOnly {
            PublicGymsSection()
        }
    }

    /// Offers the demo below an empty list, and forgets it once the reader has a wall of their own.
    private func switchDemo() async {
        guard let active = instances.active else {
            return
        }
        switch WallsTabRules.demoSwitch(isReadOnly: gates.isReadOnly, list: model.state) {
        case .offer:
            if demoWall.demo == nil || demoWall.instance != active {
                await demoWall.load(instance: active)
            }
        case .forget:
            demoWall.forget(on: active)
        case .keep:
            break
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            BWLoadingText()
        case .loaded(let list) where list.walls.isEmpty && gates.offersNewWall:
            BWEmptyState(message: "No walls yet. Create your first wall or join one with an invite link!") {
                NavigationLink(value: WallRoute.createWall) {
                    Label("New Wall", systemImage: "plus")
                }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        case .loaded(let list):
            if let savedAt = list.savedAt {
                OfflineNotice(savedAt: savedAt)
            }
            VStack(spacing: BWSpace.xl) {
                ForEach(list.walls) { wall in
                    NavigationLink(value: WallRoute.wall(wall.id)) {
                        WallCard(wall: wall)
                    }
                    .buttonStyle(.plain)
                }
            }
            footer
        case .failed(let message):
            BWEmptyState(title: "Walls are not available", message: message) {
                Button("Try again") { Task { await model.load(from: source) } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        }
    }

    private var footer: some View {
        SavedFooter(count: source?.savedWallCount() ?? 0) {
            source?.clearSaved()
            WallImageCache.shared.removeAll()
            Task { await model.load(from: source) }
        }
    }
}
