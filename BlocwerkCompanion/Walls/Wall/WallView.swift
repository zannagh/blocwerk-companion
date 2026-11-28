import SwiftUI

/// A wall's page, read-only, as the web app's offline wall view: its photos with the hold overlay, the counts, and
/// the boulder list with filters. No edit mode, settings, members or "+ New" (those stay on the web).
struct WallView: View {
    @Environment(\.wallDataSource) private var source
    @State private var model: WallViewModel

    init(wallId: UUID) {
        _model = State(initialValue: WallViewModel(wallId: wallId))
    }

    var body: some View {
        BWPage {
            BWBackTitle(title: model.data?.wall.name ?? "Wall")
            switch model.state {
            case .loading:
                BWLoadingText()
            case .failed(let message):
                BWEmptyState(title: "This wall is not available", message: message)
                WebPageCard(path: WallRoute.wall(model.wallId).webPath)
            case .loaded:
                if let data = model.data, let grid = model.grid {
                    loaded(data, grid: grid)
                }
            }
        }
        .bwTopBar()
        .task(id: source?.cacheIdentity) { await model.load(from: source) }
        .refreshable { await model.load(from: source) }
    }

    @ViewBuilder
    private func loaded(_ data: WallData, grid: WallPanelGrid) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            if let description = data.wall.description, !description.isEmpty {
                Text(description).bwFont(.secondary).foregroundStyle(.bwText)
            }
            PanelViewer(wallId: model.wallId, grid: grid)
        }
        .bwCard(padding: BWSpace.xl)
        WallStatsBar(holds: model.holdCount, boulders: model.boulderCount)
        WallBoulderSection(model: model)
    }
}
