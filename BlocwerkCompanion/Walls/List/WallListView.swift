import SwiftUI

/// My Walls: "+ New Wall", the reader's walls as cards, then what this iPhone saved for offline, and the invite box.
struct WallListView: View {
    @Environment(\.wallDataSource) private var source
    @Environment(WallLiveCenter.self) private var live
    @State private var model = WallListModel()
    @Environment(\.wallGates) private var gates

    var body: some View {
        BWPage {
            BWPageTitle(title: "My Walls") {
                if gates.offersNewWall {
                    NavigationLink(value: WallRoute.createWall) {
                        Label("New Wall", systemImage: "plus")
                    }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                }
            }
            content
            if gates.offersJoinCard {
                JoinWallCard()
            }
        }
        .refreshable { await model.load(from: source) }
        .task(id: ReloadKey(identity: source?.cacheIdentity, revision: live.listRevision)) {
            await model.load(from: source)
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
