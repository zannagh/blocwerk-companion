import SwiftUI

/// A boulder's page, read-only, in the web page's order: name, grade and badges; the rule banners; the photo with the
/// boulder's holds; the rule chips; the reader's marks and log; rating and ascents; comments; variants; styles.
/// No logging, rating, mark toggles, comment box or editing yet.
struct BoulderView: View {
    @Environment(\.wallDataSource) private var source
    @State private var model: BoulderViewModel

    init(wallId: UUID, boulderId: UUID) {
        _model = State(initialValue: BoulderViewModel(wallId: wallId, boulderId: boulderId))
    }

    var body: some View {
        BWPage {
            switch model.state {
            case .loading:
                BWBackTitle(title: "Boulder")
                BWLoadingText()
            case .failed(let message):
                BWBackTitle(title: "Boulder")
                BWEmptyState(title: "This boulder is not available", message: message)
                WebPageCard(path: WallRoute.boulder(wallId: model.wallId, boulderId: model.boulderId).webPath)
            case .loaded:
                if let data = model.data, let boulder = model.boulder, let holds = model.holds, let grid = model.grid {
                    loaded(boulder, data: data, holds: holds, grid: grid)
                }
            }
        }
        .bwTopBar()
        .liveWall(model.wallId, isLoaded: model.data != nil, cursor: model.data?.cursor) {
            await model.load(from: source)
        }
    }

    @ViewBuilder
    private func loaded(
        _ boulder: BouldersDocumentBoulder, data: WallData, holds: BoulderHolds, grid: WallPanelGrid
    ) -> some View {
        BoulderHeader(boulder: boulder, mine: data.mine)
        if let savedAt = data.savedAt {
            OfflineNotice(savedAt: savedAt)
        }
        BoulderNotices(boulder: boulder, holds: holds)
        PanelViewer(wallId: model.wallId, grid: grid, start: model.start, roles: holds.roles, stepsTo: holds.panels)
            .id(boulder.id)
        BoulderRuleChips(boulder: boulder)
        BoulderMineCard(boulderId: boulder.id, mine: data.mine)
        BoulderRatingCard(stats: boulder.stats)
        BoulderComments(comments: model.comments, isSaved: data.comments != nil)
        BoulderVariantsCard(wallId: model.wallId, family: model.family, parentId: model.parentId)
        BoulderTagsCard(boulder: boulder)
    }
}
