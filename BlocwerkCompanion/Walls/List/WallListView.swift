import SwiftUI

/// My Walls: the reader's walls as cards. Read-only, so no "New Wall" and no join box (those stay on the web).
struct WallListView: View {
    @Environment(\.wallDataSource) private var source
    @State private var model = WallListModel()

    var body: some View {
        BWPage {
            BWPageTitle("My Walls")
            content
        }
        .refreshable { await model.load(from: source) }
        .task(id: source?.cacheIdentity) { await model.load(from: source) }
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .loading:
            BWLoadingText()
        case .loaded(let walls) where walls.isEmpty:
            WebPageCard(
                path: AppTab.walls.webPath,
                message: "You are not on any wall yet. Create or join one on the web.")
        case .loaded(let walls):
            VStack(spacing: BWSpace.xl) {
                ForEach(walls) { wall in
                    NavigationLink(value: WallRoute.wall(wall.id)) {
                        WallCard(wall: wall)
                    }
                    .buttonStyle(.plain)
                }
            }
        case .failed(let message):
            BWEmptyState(title: "Walls are not available", message: message) {
                Button("Try again") { Task { await model.load(from: source) } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        }
    }
}
