import SwiftUI

/// "Wall Settings" for a wall admin, as on the web: name and description, the photo, the fallback angle, update
/// mode, the grades, the kiosk tablet and the 3D runners. The panel photos and the marker work stay on the web. A
/// moderator gets the grades only.
struct WallSettingsView: View {
    private enum ChangingCard { case undo, startAgain }

    @Environment(\.wallAdmin) private var service
    @Environment(\.wallDataSource) private var source
    @Environment(InstanceStore.self) private var instances
    @State private var model: WallAdminModel
    @State private var training: TrainingWallModel
    /// Counts what changed the whole wall: the cards that depend on it read their offers again.
    @State private var rereads = 0

    init(wallId: UUID) {
        _model = State(initialValue: WallAdminModel(wallId: wallId))
        _training = State(initialValue: TrainingWallModel(wallId: wallId))
    }

    var body: some View {
        ScrollViewReader { proxy in
            BWPage {
                BWPageTitle("Wall Settings")
                if let failure = model.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                if let settings = model.settings {
                    cards(settings, proxy)
                } else if model.failure == nil {
                    BWLoadingText()
                }
            }
        }
        .bwTopBar()
        .disabled(model.isBusy)
        .task { await model.loadSettings(service) }
        .task(id: trainingKey) {
            if let trainingService {
                await training.load(trainingService)
            }
        }
    }

    @ViewBuilder
    private func cards(_ settings: WallSettings, _ proxy: ScrollViewProxy) -> some View {
        if model.isAdmin {
            WallReportsCard(wallId: model.wallId)
            JoinRequestsCard(wallId: model.wallId)
            wallCards(settings)
            UpdateUndoCard(wallId: model.wallId, reread: rereads) { await readAgain(from: .undo, proxy) }
                .id(ChangingCard.undo)
            StartAgainCard(wallId: model.wallId, reread: rereads) { await readAgain(from: .startAgain, proxy) }
                .id(ChangingCard.startAgain)
            LinkedHoldWinnerCard(wallId: model.wallId)
            WallCatalogsCard(wallId: model.wallId)
        }
        if model.mayChangeGrades {
            WallGradesCard(isAllowed: settings.inBetweenGrades) { allowed in Task { await allowGrades(allowed) } }
        }
        if model.isAdmin {
            WallKioskCard(
                wallId: model.wallId, settings: settings,
                change: { change in Task { await model.change(service, change) } },
                setScanView: { await model.setScanViewOnKiosk(service, $0) })
            WallRunnersCard(wallId: model.wallId, neverUsesServersOwn: settings.deploymentRunnerOptOut) { never in
                Task { await model.change(service, WallSettingsChange(deploymentRunnerOptOut: never)) }
            }
            PublicWallCard(wallId: model.wallId)
            if let trainingService {
                TrainingWallCard(model: training, service: trainingService)
            }
            WallGymCard(wallId: model.wallId)
        } else {
            Text("Only the wall's admins can change its other settings.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }

    private var trainingService: (any TrainingWallService)? {
        instances.client.map(HTTPWallTrainingService.init)
    }

    /// Read once the key held is the active instance's own.
    private var trainingKey: Bool {
        instances.auth.keyReadFor == instances.active
    }

    /// The wall itself: its name, photos, angle and update mode.
    @ViewBuilder
    private func wallCards(_ settings: WallSettings) -> some View {
        WallDetailsCard(settings: settings) { name, description in
            Task { await model.change(service, WallSettingsChange(name: name, description: description ?? "")) }
        }
        WallPhotoCard(wallId: model.wallId, settings: settings) { data, type, autoDetect in
            Task { await model.uploadPhoto(service, data: data, contentType: type, autoDetect: autoDetect) }
        }
        EarlierPhotosCard(wallId: model.wallId, reread: rereads)
        HoldColorsButton(wallId: model.wallId)
        WallAngleCard(angle: settings.angle) { angle in
            Task { await model.change(service, WallSettingsChange(angle: angle)) }
        }
        BWCard(title: "Update mode") {
            WallToggleRow(
                title: "Update mode: hide this wall from others",
                hint: "Turn it on while you work if climbers should not see a half-updated wall: everyone except you "
                    + "sees a \"being updated\" notice. It does not update anything by itself.",
                isOn: settings.underMaintenance
            ) { on in Task { await model.change(service, WallSettingsChange(underMaintenance: on)) } }
        }
    }

    /// The grade pickers go by the wall document, so it is read again.
    private func allowGrades(_ allowed: Bool) async {
        if await model.setInBetweenGrades(service, allowed: allowed) {
            _ = try? await source?.wall(model.wallId)
        }
    }

    /// After an undo or an emptied wall: the other cards, its settings (the angle changes too) and its documents.
    /// The card is much shorter by then: it is brought back into view, or its message would stand above the screen.
    private func readAgain(from card: ChangingCard, _ proxy: ScrollViewProxy) async {
        rereads += 1
        withAnimation { proxy.scrollTo(card, anchor: .top) }
        await model.rereadSettings(service)
        _ = try? await source?.wall(model.wallId)
    }
}
