import SwiftUI

/// "Link holds across panels" for the wall's hold editors, as the web's tool: two live panels, a hold tapped on each,
/// then "Link hold". With more than two panels either side can show another one. Finalized links show the way back.
struct PanelLinkPage: View {
    let wallId: UUID

    @Environment(\.wallDataSource) private var dataSource
    @Environment(InstanceStore.self) private var instances
    @State private var model: PanelLinkModel?
    @State private var failure: String?

    var body: some View {
        BWPage {
            BWPageTitle(PanelLinkText.title)
            Text(PanelLinkText.intro)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            if let failure {
                BWNotice(text: failure, kind: .danger)
            } else if let model, model.isLoaded {
                content(model)
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .task(id: dataSource?.cacheIdentity) { await start() }
    }

    @ViewBuilder
    private func content(_ model: PanelLinkModel) -> some View {
        if model.isFinalized {
            finalizedNote(model)
        }
        if model.panels.count < 2 {
            BWNotice(text: PanelLinkText.needsTwoPanels, kind: .info)
        } else {
            if model.panels.count > 2 {
                PanelLinkPicker(model: model)
            }
            PanelLinkPhoto(wallId: wallId, side: .left, model: model)
            PanelLinkPhoto(wallId: wallId, side: .right, model: model)
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            actions(model)
            Text(PanelLinkText.legend)
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            PanelLinkList(model: model)
        }
    }

    private func finalizedNote(_ model: PanelLinkModel) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(PanelLinkText.finalizedNote)
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Button(PanelLinkText.showReminder) { Task { await model.setFinalized(false) } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(model.isBusy)
        }
    }

    private func actions(_ model: PanelLinkModel) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                Button("Clear selection") { model.clearSelection() }
                    .buttonStyle(BWSecondaryButtonStyle())
                    .disabled(model.pick(.left) == nil && model.pick(.right) == nil)
                Button(model.isBusy ? "Linking..." : "Link hold") { Task { await model.link() } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(!model.canLink)
            }
            Text(PanelLinkText.linkedThisSession(model.createdCount))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }

    private func start() async {
        guard let dataSource else {
            failure = "Sign in to link holds."
            return
        }
        do {
            let data = try await dataSource.wall(wallId)
            let panels = WallPanelGrid(wall: data.wall, holds: data.holds).panels.filter { $0.id != nil && !$0.isOutdated }
            guard let source = await source(data, panelCount: panels.count) else {
                failure = "Sign in to link holds."
                return
            }
            let next = PanelLinkModel(panels: panels, source: source)
            model = next
            await next.load()
        } catch {
            failure = WallListModel.message(for: error)
        }
    }

    private func source(_ data: WallData, panelCount: Int) async -> HoldLinkSource? {
        if DebugLaunch.usesWallFixtures, let dataSource {
            return .fixture(data, pairs: await dataSource.facts(wallId).linkPairs ?? [], panelCount: panelCount)
        }
        return instances.client.map { HoldLinkSource.instance($0, wallId: wallId) }
    }
}
