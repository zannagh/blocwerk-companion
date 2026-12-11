import SwiftUI

/// The wall carousel's middle page: the photos with the hold overlay, the counts, Invite and Visit, and the
/// editor's link reminder.
struct WallOverviewPage: View {
    let model: WallViewModel
    let data: WallData
    let grid: WallPanelGrid
    let open: (WallPage) -> Void

    @Environment(\.wallDataSource) private var dataSource
    @State private var showsKeptHolds = false
    /// The page was shown before: coming back (from the link tool, say) reads the link facts again.
    @State private var hasAppeared = false

    var body: some View {
        BWPage {
            if let savedAt = data.savedAt {
                OfflineNotice(savedAt: savedAt)
            }
            WallUpdateBanner(wallId: model.wallId, isAdmin: model.facts.isAdmin == true || DebugLaunch.usesWallFixtures)
            WallLookOverBanner(wallId: model.wallId)
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                if let description = data.wall.description, !description.isEmpty {
                    Text(description).bwFont(.secondary).foregroundStyle(.bwText)
                }
                PanelViewer(
                    wallId: model.wallId, grid: grid, usageCounts: model.usageCounts, showsKeptHolds: showsKeptHolds)
            }
            .bwCard(padding: BWSpace.xl)
            // Over the rows below, so the magnifier may hang past the photo.
            .zIndex(1)
            WallStatsBar(
                holds: model.holdCount, boulders: model.boulderCount, members: model.facts.memberCount, open: open)
            WallActionsRow(wallId: model.wallId)
            if model.facts.mayEditHolds == true || DebugLaunch.usesWallFixtures, let kept = model.keptHoldCount, kept > 0 {
                Toggle("Show holds the last update did not find (\(kept))", isOn: $showsKeptHolds)
                    .toggleStyle(.switch)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
            }
            View3DLink(wallId: model.wallId)
            if let links = model.facts.links, links.showsHint {
                PanelLinkCallout(wallId: model.wallId, status: links) { notice in
                    model.notice = notice
                    await model.load(from: dataSource)
                }
            }
        }
        .onAppear {
            if hasAppeared {
                Task { await model.reloadFacts(from: dataSource) }
            }
            hasAppeared = true
        }
    }
}
