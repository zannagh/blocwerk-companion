import SwiftUI

/// A wall's page, read-only, as the web app's phone carousel: Activity, Members, the overview (photos with the
/// hold overlay, the counts, Invite and Visit), the boulder list, and the wall's details, with the dots below.
/// The pages the app cannot show yet open on the web.
struct WallView: View {
    @Environment(\.wallDataSource) private var source
    @Environment(\.wallAdmin) private var admin
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallGates) private var gates
    /// The settings, read only for an older server whose wall document does not say update mode.
    @State private var settings: WallSettings?
    @State private var model: WallViewModel
    @State private var page = DebugLaunch.wallPage ?? .overview
    /// The people of a public wall as its visitor sees them, for two pages.
    @State private var visited = VisitorWallModel()
    /// The page asked for, shown again when it is opened while it is in front.
    private let asked: WallPage?
    @Environment(WallNavigator.self) private var navigator: WallNavigator?
    /// This page's hold on the swipe back's step (the boulder browser's levels).
    @State private var backStepOwner = UUID()

    init(wallId: UUID, page: WallPage? = nil) {
        asked = page
        _model = State(initialValue: WallViewModel(wallId: wallId))
        _page = State(initialValue: page ?? DebugLaunch.wallPage ?? .overview)
    }

    var body: some View {
        VStack(spacing: 0) {
            switch model.state {
            case .loading:
                BWLoadingText()
                Spacer()
            case .failed(let message):
                BWPage {
                    BWEmptyState(title: "This wall is not available", message: message)
                    WebPageCard(path: WallRoute.wall(model.wallId).webPath)
                }
            case .loaded:
                if let data = model.data, WallUpdateMode.hides(data.wall, readerId: auth.readerId, settings: settings) {
                    WallMaintenanceView(name: data.wall.name)
                } else if let data = model.data, let grid = model.grid {
                    pager(data, grid: grid)
                }
            }
        }
        .background(.bwBg)
        // The wall's name once, in the top bar; back is the system's left-edge swipe.
        .bwTopBar(model.data?.wall.name)
        .onAppear { registerBackStep() }
        .onChange(of: page) { registerBackStep() }
        .onChange(of: navigator?.openings) { page = asked ?? page }
        .onDisappear { WallsBackStep.unregister(backStepOwner) }
        .onChange(of: auth.markReader.keyTag) {
            model.forgetFacts()
            Task { await model.reloadFacts(from: source) }
        }
        .liveWall(model.wallId, isLoaded: model.data != nil, cursor: model.data?.cursor) {
            await model.load(from: source)
            let wallId = model.wallId
            settings = await WallUpdateMode.settings(for: model.data?.wall, keeping: settings) { [admin] in
                try await admin?.settings(wallId)
            }
        }
    }

    /// The swipe back from the boulder list goes up one browser level before it leaves the wall.
    private func registerBackStep() {
        let onBoulders = page == .boulders
        WallsBackStep.register(backStepOwner) { [model] in
            withAnimation(.easeOut(duration: 0.15)) { model.stepUp(onBoulders: onBoulders) }
        }
    }

    private func pager(_ data: WallData, grid: WallPanelGrid) -> some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                ForEach(WallPage.allCases) { page in
                    content(of: page, data: data, grid: grid)
                        .tag(page)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .holdsStillUnderLens()
            BWPageDots(pages: WallPage.allCases, selection: $page, title: \.title)
        }
    }

    @ViewBuilder
    private func content(of page: WallPage, data: WallData, grid: WallPanelGrid) -> some View {
        switch page {
        case .overview:
            WallOverviewPage(model: model, data: data, grid: grid) { next in
                withAnimation { self.page = next }
            }
        case .boulders:
            BWPage { WallBoulderSection(model: model) }.defaultScrollAnchor(DebugLaunch.pageAnchor)
                // Over the page, not the list: a restore's toast shows wherever the list is scrolled.
                .bwToast(Bindable(model).notice)
        case .details:
            WallDetailsPage(wallId: model.wallId, // The captured fixtures are read as their dev owner, an admin of every wall (debug builds only).
            isAdmin: gates.isAdmin(model.facts.isAdmin == true || DebugLaunch.usesWallFixtures))
        case .members where !gates.showsMembersPage:
            lookingOnly(ReadOnlyWallPage(
                page: .members, message: "The wall's climbers are listed here for its members.", action: "join a wall"))
        case .members:
            WallMembersPage(wallId: model.wallId)
        case .activity where !gates.showsActivityPage:
            lookingOnly(ReadOnlyWallPage(
                page: .activity, message: "Ticks, comments and new boulders show here for the wall's climbers.",
                action: "see your walls' activity"))
        case .activity:
            WallActivityPage(wallId: model.wallId, cursor: model.data?.cursor)
        }
    }

    /// A public wall shows its visitors something of its people; the demo and a shared wall do not.
    @ViewBuilder
    private func lookingOnly(_ signIn: ReadOnlyWallPage) -> some View {
        if let source = source as? PublicWallDataSource {
            VisitorWallPage(page: signIn.page, source: source, model: visited) { signIn }
        } else {
            signIn
        }
    }
}
