import SwiftUI

/// "Wall Settings" for a wall admin, as on the web: name and description, the photo, the fallback angle, update
/// mode, the kiosk tablet and the 3D runners. The panel photos and the marker work stay on the web.
struct WallSettingsView: View {
    private enum ChangingCard { case undo, startAgain }

    @Environment(\.wallAdmin) private var service
    @Environment(\.wallDataSource) private var source
    @State private var model: WallAdminModel
    /// Counts what changed the whole wall: the cards that depend on it read their offers again.
    @State private var rereads = 0

    init(wallId: UUID) {
        _model = State(initialValue: WallAdminModel(wallId: wallId))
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
    }

    @ViewBuilder
    private func cards(_ settings: WallSettings, _ proxy: ScrollViewProxy) -> some View {
        if model.isAdmin {
            WallReportsCard(wallId: model.wallId)
            JoinRequestsCard(wallId: model.wallId)
        }
        WallDetailsCard(settings: settings) { name, description in
            Task { await model.change(service, WallSettingsChange(name: name, description: description ?? "")) }
        }
        WallPhotoCard(wallId: model.wallId, settings: settings) { data, type, autoDetect in
            Task { await model.uploadPhoto(service, data: data, contentType: type, autoDetect: autoDetect) }
        }
        if model.isAdmin {
            EarlierPhotosCard(wallId: model.wallId, reread: rereads)
        }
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
        if model.isAdmin {
            UpdateUndoCard(wallId: model.wallId, reread: rereads) { await readAgain(from: .undo, proxy) }
                .id(ChangingCard.undo)
            StartAgainCard(wallId: model.wallId, reread: rereads) { await readAgain(from: .startAgain, proxy) }
                .id(ChangingCard.startAgain)
        }
        LinkedHoldWinnerCard(wallId: model.wallId)
        WallKioskCard(wallId: model.wallId, settings: settings) { change in Task { await model.change(service, change) } }
        WallRunnersCard(wallId: model.wallId, neverUsesServersOwn: settings.deploymentRunnerOptOut) { never in
            Task { await model.change(service, WallSettingsChange(deploymentRunnerOptOut: never)) }
        }
        PublicWallCard(wallId: model.wallId)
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
