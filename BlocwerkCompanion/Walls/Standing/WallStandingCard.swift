import SwiftUI

/// On a wall's page, for its members: where the first photo's hold search and the newest 3D scan stand, with the ways on.
struct WallStandingCard: View {
    let wallId: UUID
    /// The first panel's photo, for the live view of its hold search.
    var photoSha: String?
    var mayEditHolds = false
    var isAdmin = false
    /// The live view of the hold search is showing, with the photo in it.
    @Binding var isWatched: Bool
    /// What the page's other cards say already.
    let cards: WallCardsShown
    /// The wall has something new.
    let reload: @MainActor () async -> Void

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @Environment(\.wallDataSource) private var dataSource
    @Environment(\.showWallRoutes) private var showWallRoutes
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: WallStandingModel?
    @State private var sheet: WallStandingSheet?
    /// The search was not over when the page opened: it may have stored the holds and still suggest pull directions.
    @State private var isDirected = false

    private var current: WallStandingModel? {
        model?.wallId == wallId ? model : nil
    }

    private var lines: WallPageStanding {
        current?.standing?.shown(beside: cards) ?? WallPageStanding()
    }

    /// While the photo is searched, and after that until the reader goes on. The line itself may be left to another card.
    private var search: (sha: String, ask: RecognitionFeed.Ask)? {
        let isSearched = WallPageStanding.showsSearch(
            photo: current?.standing?.photo, isDirected: isDirected, isWatched: isWatched)
        guard isSearched, let photoSha, let ask = RecognitionSources.wall(wallId, client: instances.client) else {
            return nil
        }
        return (photoSha, ask)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let search {
                watch(sha: search.sha, ask: search.ask)
            } else if let photo = lines.photo {
                line(photo)
            }
            if let failure = current?.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if let scan = lines.scan {
                WallStandingLine(text: scan.text, busy: scan.busy, alert: scan.alert) { actions(scan) }
            }
        }
        // The gap above, only with something to say (the page stacks this without spacing).
        .padding(.top, lines.isEmpty && current?.failure == nil && !isWatched ? 0 : BWSpace.xxl)
        .sheet(item: $sheet, onDismiss: { Task { await current?.refresh() } }, content: page)
        .task(id: WallProgressCard.PollKey(wallId: wallId, isActive: scenePhase == .active)) { await follow() }
        .task(id: mayEditHolds ? wallId : nil) { await askForDirections() }
    }

    private func line(_ photo: PhotoStanding) -> some View {
        WallStandingLine(text: photo.text, busy: photo.busy, alert: photo.alert) { retry(photo) }
    }

    private func watch(sha: String, ask: @escaping RecognitionFeed.Ask) -> some View {
        let (wall, source) = (wallId, dataSource)
        return RecognitionWatch(
            load: {
                if let sample = RecognitionSources.samplePhoto {
                    return sample
                }
                return (try? await source?.image(wallId: wall, sha: sha, width: 1600)).flatMap(UIImage.init(data:))
            },
            ask: ask, mayEdit: mayEditHolds, ways: ways, watched: { isWatched = $0 }
        ) {
            if let photo = lines.photo {
                line(photo)
            }
        }
        .id(wall)
        .onDisappear { isWatched = false }
    }

    private var ways: RecognitionWays {
        RecognitionWays(
            goOn: .init(title: mayEditHolds ? "Look it over" : "Show the wall") {
                await leave(to: mayEditHolds ? .holdEditor(wallId) : nil)
            },
            anotherPhoto: isAdmin ? .init(title: "Use another photo") { await leave(to: .panelPhotos(wallId)) } : nil,
            withoutHolds: .init(title: mayEditHolds ? "Add holds by hand" : "Show the wall") {
                await leave(to: mayEditHolds ? .holdEditor(wallId) : nil)
            })
    }

    /// On from the end of the search. The page may not have read the stored holds yet.
    private func leave(to route: WallRoute?) async {
        await current?.refresh()
        (isWatched, isDirected) = (false, false)
        if let route {
            showWallRoutes([.wall(wallId), route])
        }
    }

    /// The wall's standing says nothing of the directions. Asked once, and only for who gets to see them.
    private func askForDirections() async {
        isDirected = false
        if mayEditHolds, let ask = RecognitionSources.wall(wallId, client: instances.client) {
            isDirected = (try? await ask(nil, nil))?.isOver == false
        }
    }

    private func follow() async {
        if model?.wallId != wallId {
            model = nil
        }
        guard scenePhase == .active, let model = model ?? makeModel() else {
            return
        }
        self.model = model
        await model.follow()
    }

    private func makeModel() -> WallStandingModel? {
        WallStandingServices.current(instances: instances, source: dataSource, isSignedIn: auth.state.isSignedIn)
            .map { WallStandingModel(wallId: wallId, service: $0, reload: reload) }
    }

    @ViewBuilder
    private func retry(_ photo: PhotoStanding) -> some View {
        if photo.canRetry {
            Button("Retry hold detection") { Task { await current?.retryPhoto() } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(current?.isRetrying == true)
        }
    }

    @ViewBuilder
    private func actions(_ scan: ScanStanding) -> some View {
        if scan.canStart, let start = scan.start, let scanId = scan.scanId {
            Button(start) { sheet = .process(scanId: scanId) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        if scan.scanAgain {
            Button("Scan again") { sheet = .scanAgain(since: .now) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        if scan.checkModel, let scanId = scan.scanId {
            Button("Check the 3D model") { sheet = .checkModel(scanId: scanId) }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        }
        if scan.openUpdate {
            Button("Open the update") { showWallRoutes([.wall(wallId), .wallUpdate(wallId)]) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    @ViewBuilder
    private func page(_ sheet: WallStandingSheet) -> some View {
        switch sheet {
        case .process(let scanId):
            ScanProcessSheet(wallId: wallId, scanId: scanId) { self.sheet = nil }
        case .scanAgain(let since):
            NavigationStack {
                WallScanView()
                    .toolbarVisibility(.hidden, for: .navigationBar)
            }
            // An upload started from here begins with this wall chosen.
            .environment(\.scanAgain, ScanAgain(wallId: wallId, since: since))
        case .checkModel(let scanId):
            BWPage {
                BWCard(title: "The wall's 3D model") {
                    ScanProposalView(
                        wallId: wallId, scanId: scanId,
                        openWall: {
                            self.sheet = nil
                            Task { await reload() }
                        },
                        scanAgain: { self.sheet = nil }, inList: true)
                }
            }
        }
    }
}
