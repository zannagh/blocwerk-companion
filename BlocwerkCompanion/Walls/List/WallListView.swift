import SwiftUI

/// My Walls: the reader's walls as cards, then what this iPhone saved for offline. Read-only, so no "New Wall" and
/// no join box (those stay on the web).
struct WallListView: View {
    @Environment(\.wallDataSource) private var source
    @Environment(WallLiveCenter.self) private var live
    @State private var model = WallListModel()

    var body: some View {
        BWPage {
            BWPageTitle("My Walls")
            content
            JoinWallCard()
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
        case .loaded(let list) where list.walls.isEmpty:
            WebPageCard(
                path: AppTab.walls.webPath,
                message: "You are not on any wall yet. Create or join one on the web.")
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
