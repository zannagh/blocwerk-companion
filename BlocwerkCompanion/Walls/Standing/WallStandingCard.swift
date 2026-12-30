import SwiftUI

/// On a wall's page, for its members: where the first photo's hold search and the newest 3D scan stand, with the ways on.
struct WallStandingCard: View {
    let wallId: UUID
    /// The first panel's photo, for the live view of its hold search.
    var photoSha: String?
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

    private var current: WallStandingModel? {
        model?.wallId == wallId ? model : nil
    }

    private var lines: WallPageStanding {
        current?.standing?.shown(beside: cards) ?? WallPageStanding()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let photo = lines.photo {
                if photo.busy, let photoSha, let client = instances.client {
                    watch(photo, sha: photoSha, client: client)
                } else {
                    line(photo)
                }
            }
            if let failure = current?.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if let scan = lines.scan {
                WallStandingLine(text: scan.text, busy: scan.busy, alert: scan.alert) { actions(scan) }
            }
        }
        // The gap above, only with something to say (the page stacks this without spacing).
        .padding(.top, lines.isEmpty && current?.failure == nil ? 0 : BWSpace.xxl)
        .sheet(item: $sheet, onDismiss: { Task { await current?.refresh() } }, content: page)
        .task(id: WallProgressCard.PollKey(wallId: wallId, isActive: scenePhase == .active)) { await follow() }
    }

    private func line(_ photo: PhotoStanding) -> some View {
        WallStandingLine(text: photo.text, busy: photo.busy, alert: photo.alert) { retry(photo) }
    }

    private func watch(_ photo: PhotoStanding, sha: String, client: APIClient) -> some View {
        let (wall, source) = (wallId, dataSource)
        return RecognitionWatch(
            load: { (try? await source?.image(wallId: wall, sha: sha, width: 1600)).flatMap(UIImage.init(data:)) },
            ask: { try await client.recognition(.wall(wall), attempt: $0, since: $1) }
        ) {
            line(photo)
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
