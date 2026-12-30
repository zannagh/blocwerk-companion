import SwiftUI

/// The wall carousel's middle page: the photos with the hold overlay, the counts, Invite and Visit, the
/// pages for running the wall, the editor's link reminder, and leaving the wall.
struct WallOverviewPage: View {
    let model: WallViewModel
    let data: WallData
    let grid: WallPanelGrid
    let open: (WallPage) -> Void

    @Environment(\.wallDataSource) private var dataSource
    @Environment(InstanceStore.self) private var instances
    @Environment(\.wallGates) private var gates
    @State private var suggestions: HoldLinkSuggestionsModel?
    @State private var showsKeptHolds = false
    /// What the cards above and below the standing lines say already.
    @State private var cards = WallCardsShown()
    /// The first photo's hold search shows on the photo itself, which then is not here a second time.
    @State private var watchesSearch = false
    /// Counts what the standing lines saw happen, so the update banner looks again.
    @State private var wallNews = 0
    /// The page was shown before: coming back (from the link tool, say) reads the link facts again.
    @State private var hasAppeared = false

    var body: some View {
        BWPage {
            if let savedAt = data.savedAt {
                OfflineNotice(savedAt: savedAt)
            }
            if !(dataSource is PublicWallDataSource) {
                notes
            }
            if gates.showsLookOverBanner {
                WallLookOverBanner(
                    wallId: model.wallId, mayEditHolds: mayEditHolds)
            }
            if !watchesSearch {
                photos
            }
            WallStatsBar(
                holds: model.holdCount, boulders: model.boulderCount, members: model.facts.memberCount, open: open)
            WallMeasuredAngleLines(wall: data.wall)
            if gates.showsInviteRow {
                WallActionsRow(wallId: model.wallId)
            } else {
                SignInPrompt(action: "invite climbers")
            }
            if gates.showsManageCard {
                WallManageCard(wallId: model.wallId, isAdmin: isAdmin, mayEditHolds: mayEditHolds)
            }
            if mayEditHolds, let kept = model.keptHoldCount, kept > 0 {
                Toggle("Show holds the last update did not find (\(kept))", isOn: $showsKeptHolds)
                    .toggleStyle(.switch)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
            }
            View3DLink(wallId: model.wallId)
            HoldInventoryLink(wallId: model.wallId)
            if let links = model.facts.links, links.showsHint {
                PanelLinkCallout(wallId: model.wallId, status: links) { notice in
                    model.notice = notice
                    await model.load(from: dataSource)
                }
            }
            if let suggestions {
                HoldLinkSuggestionsHint(wallId: model.wallId, model: suggestions, shas: panelShas) {
                    await model.load(from: dataSource)
                }
            }
            if gates.offersLeaving(isMember: model.facts.memberCount != nil || DebugLaunch.usesWallFixtures) {
                WallEndLink(wallId: model.wallId, isOwner: isOwner)
            }
        }
        .onAppear {
            if hasAppeared {
                Task { await model.reloadFacts(from: dataSource) }
            }
            hasAppeared = true
        }
        // Wall admins only, as on the web; the hint stays hidden where the instance has no suggestions for the app.
        .task(id: model.facts.isAdmin) { await loadSuggestions() }
    }

    private var photos: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            if let description = data.wall.description, !description.isEmpty {
                Text(description).bwFont(.secondary).foregroundStyle(.bwText)
            }
            PanelViewer(
                wallId: model.wallId, grid: grid, usageCounts: model.usageCounts, knowsUsage: model.knowsUsage,
                showsKeptHolds: showsKeptHolds, offersEdit: mayEditHolds)
        }
        .bwCard(padding: BWSpace.xl)
    }

    /// What waits on the wall. No spacing in the outer stack: a card with nothing to say adds no gap, and one that
    /// shows brings its own above itself.
    private var notes: some View {
        VStack(alignment: .leading, spacing: 0) {
            WallUpdateBanner(
                wallId: model.wallId, isAdmin: model.facts.isAdmin == true || DebugLaunch.usesWallFixtures,
                boulders: data.visibleBoulders, news: wallNews) { cards.tell($0) }
            ScanFirstWallBanner(wallId: model.wallId)
            WallStandingCard(
                wallId: model.wallId, photoSha: grid.panels.compactMap(\.sha).first, mayEditHolds: mayEditHolds,
                isAdmin: isAdmin == true, isWatched: $watchesSearch, cards: cards
            ) {
                wallNews += 1
                await model.load(from: dataSource)
            }
            // Wall admins only, as the route is; the card shows nothing while no job is queued or running.
            if model.facts.isAdmin == true, !DebugLaunch.usesWallFixtures {
                WallProgressCard(wallId: model.wallId, hidesPhotos: watchesSearch) { cards.tell($0) }
            }
        }
        // The progress card goes without a word when its reader is no admin any more.
        .onChange(of: model.facts.isAdmin) { _, isAdmin in
            if isAdmin != true {
                cards.tell(nil as OnboardingProgress?)
            }
        }
    }

    /// The reader's own wall list says it, so it is nil for somebody who is no member. The captured fixtures are read
    /// as their owner.
    private var isAdmin: Bool? {
        DebugLaunch.usesWallFixtures ? !DebugLaunch.isPlainMember && !DebugLaunch.isModerator : model.facts.isAdmin
    }

    /// An instance that does not say it gets "Leave wall"; the page behind it reads the settings and knows.
    private var isOwner: Bool {
        DebugLaunch.usesWallFixtures ? !DebugLaunch.isPlainMember && !DebugLaunch.isModerator : model.facts.isOwner == true
    }

    /// As the instance says it; the captured fixtures are read as their owner.
    private var mayEditHolds: Bool {
        model.facts.mayEditHolds == true || (DebugLaunch.usesWallFixtures && !DebugLaunch.isPlainMember)
    }

    private var panelShas: [UUID: String] {
        Dictionary(grid.panels.compactMap { panel in panel.id.flatMap { id in panel.sha.map { (id, $0) } } }) { first, _ in first }
    }

    private func loadSuggestions() async {
        guard model.facts.isAdmin == true, !DebugLaunch.usesWallFixtures, let client = instances.client else {
            suggestions = nil
            return
        }
        let next = HoldLinkSuggestionsModel(source: .instance(client, wallId: model.wallId))
        await next.load()
        suggestions = next
    }
}
