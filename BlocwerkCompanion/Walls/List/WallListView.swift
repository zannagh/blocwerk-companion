import SwiftUI

/// My Walls: "+ New Wall", the reader's walls as cards, then what this iPhone saved for offline, and the invite box.
/// With no wall yet, the instance's demo wall is offered below; it goes (with its files) with the first wall of one's
/// own. Signed out, the demo is the list, under the hint to sign in.
struct WallListView: View {
    @Environment(\.wallDataSource) private var source
    @Environment(WallLiveCenter.self) private var live
    @Environment(MarkQueue.self) private var queue
    @State private var model = WallListModel()
    @Environment(\.wallGates) private var gates
    @Environment(DemoWallReader.self) private var demoWall
    @Environment(InstanceStore.self) private var instances

    var body: some View {
        BWPage {
            if gates.isReadOnly {
                SignInBanner()
            }
            BWPageTitle(title: gates.isReadOnly ? "Walls" : "My Walls") {
                if gates.offersNewWall {
                    NavigationLink(value: WallRoute.createWall) {
                        Label("New Wall", systemImage: "plus")
                    }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            }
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
        }
        .refreshable { await model.load(from: source) }
        .task(id: ReloadKey(identity: source?.cacheIdentity, revision: live.listRevision)) {
            await model.load(from: source)
        }
        .task(id: model.state) { await switchDemo() }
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
