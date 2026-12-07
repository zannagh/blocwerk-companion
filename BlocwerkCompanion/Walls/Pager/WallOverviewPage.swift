import SwiftUI

/// The wall carousel's middle page: the photos with the hold overlay, the counts, Invite and Visit, and the
/// editor's link reminder.
struct WallOverviewPage: View {
    let model: WallViewModel
    let data: WallData
    let grid: WallPanelGrid
    let open: (WallPage) -> Void

    var body: some View {
        BWPage {
            if let savedAt = data.savedAt {
                OfflineNotice(savedAt: savedAt)
            }
            WallLookOverBanner(wallId: model.wallId)
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                if let description = data.wall.description, !description.isEmpty {
                    Text(description).bwFont(.secondary).foregroundStyle(.bwText)
                }
                PanelViewer(wallId: model.wallId, grid: grid, usageCounts: model.usageCounts)
            }
            .bwCard(padding: BWSpace.xl)
            // Over the rows below, so the magnifier may hang past the photo.
            .zIndex(1)
            WallStatsBar(
                holds: model.holdCount, boulders: model.boulderCount, members: model.facts.memberCount, open: open)
            WallActionsRow(wallId: model.wallId)
            View3DLink(wallId: model.wallId)
            if let links = model.facts.links, links.showsHint {
                PanelLinkCallout(wallId: model.wallId, status: links)
            }
        }
    }
}
