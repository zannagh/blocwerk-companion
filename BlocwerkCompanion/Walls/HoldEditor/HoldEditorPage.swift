import SwiftUI

/// "Edit holds" for the wall's hold editors, one panel photo at a time as on the web: pick a hold to change it, add
/// one where it is missing, then save the panel's changes together. Switching panels with unsaved changes asks first.
struct HoldEditorPage: View {
    let wallId: UUID

    @Environment(\.wallDataSource) private var dataSource
    @Environment(InstanceStore.self) private var instances
    @State private var panels: [WallPanel] = []
    @State private var data: WallData?
    @State private var model: HoldEditorModel?
    @State private var isAdding = false
    @State private var asksToSwitch: WallPanel?
    @State private var failure: String?
    @State private var asksToLeave = false
    /// Where "Discard & leave" goes: back (nil), or what the top bar's Blocwerk asked for.
    @State private var leaving: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.goToWalls) private var goToWalls
    @State private var cropping: WallPanel?
    /// A crop or its undo was saved while the crop sheet was open: the panel reopens when it closes.
    @State private var cropChanged = false
    @State private var redetecting: WallPanel?
    @State private var tools: HoldToolsModel?
    /// Wall admins crop panel photos, as on the web.
    @State private var isAdmin = false
    /// This page's token for the shared swipe-back guard: leaving clears only the guard it set.
    @State private var guardToken = UUID()

    var body: some View {
        BWPage {
            BWPageTitle("Edit holds")
            if let failure {
                BWNotice(text: failure, kind: .danger)
            }
            if panels.count > 1 {
                panelPicker
            }
            if let model, let panel = panels.first(where: { $0.id == model.panelId }) {
                HoldEditorPanel(wallId: wallId, panel: panel, model: model, isAdding: $isAdding, tools: tools,
                                crop: isAdmin && instances.client != nil && !DebugLaunch.usesWallFixtures ? { cropping = panel } : nil,
                                redetect: instances.client != nil && !DebugLaunch.usesWallFixtures ? { redetecting = panel } : nil)
            } else if failure == nil {
                BWLoadingText()
            }
        }
        .bwTopBar()
        // The top bar's Blocwerk (back to all walls) asks first too, as the swipe back does.
        .environment(\.goToWalls, goToWalls.map { go in { leave(then: go) } })
        // With unsaved changes, the edge swipe back and the escape gesture ask first.
        .onChange(of: model?.hasChanges ?? false, initial: true) { _, unsaved in
            armGuard(unsaved)
        }
        // A tab switch takes the page off screen and back without a change: the guard is set again when it shows.
        .onAppear { armGuard(model?.hasChanges ?? false) }
        // Off screen (another tab, a pushed page) the swipe back is not this page's; the question for clearing the stack
        // stays until the editor leaves the Walls stack (WallsTab ends it then).
        .onDisappear { WallsLeaveGuard.releaseBack(guardToken) }
        .accessibilityAction(.escape) {
            leave(then: nil)
        }
        .confirmationDialog(HoldEditorText.leaveQuestion, isPresented: $asksToLeave, titleVisibility: .visible) {
            Button("Discard & leave", role: .destructive) {
                model?.discard()
                // Nothing is unsaved any more: what follows (a wall opened, the stack cleared) is not asked again.
                armGuard(false)
                if let leaving {
                    leaving()
                } else {
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .task(id: dataSource?.cacheIdentity) {
            await loadWall()
            isAdmin = await dataSource?.facts(wallId).isAdmin ?? false
        }
        // An applied re-detect changed the panel's holds: they are read again when the review closes.
        .sheet(item: $redetecting, onDismiss: { Task { await model?.load() } }) { panel in
            if let panelId = panel.id, let client = instances.client {
                RedetectSheet(wallId: wallId, panelId: panelId, client: client)
            }
        }
        // However the crop sheet closes, a crop or undo saved in it reopens the panel on its new photo.
        .sheet(item: $cropping, onDismiss: reopenAfterCrop) { panel in
            if let panelId = panel.id, let client = instances.client, let model {
                PanelCropSheet(wallId: wallId, panelId: panelId, sha: panel.sha, holds: model.holds, client: client) {
                    cropChanged = true
                }
            }
        }
        .confirmationDialog(HoldEditorText.switchQuestion, isPresented: Binding(
            get: { asksToSwitch != nil }, set: { if !$0 { asksToSwitch = nil } }), titleVisibility: .visible) {
            Button("Discard & switch", role: .destructive) {
                if let panel = asksToSwitch {
                    open(panel)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var panelPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: BWSpace.s) {
                ForEach(panels, id: \.self) { panel in
                    let isOn = panel.id == model?.panelId
                    let title = "Panel \(panel.col + 1)·\(panel.row + 1)"
                    if isOn {
                        Button(title) {}
                            .buttonStyle(BWPrimaryButtonStyle(compact: true))
                            .accessibilityAddTraits(.isSelected)
                    } else {
                        Button(title) {
                            if model?.hasChanges == true {
                                asksToSwitch = panel
                            } else {
                                open(panel)
                            }
                        }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    }
                }
            }
        }
    }

    /// While the panel has unsaved changes, the swipe back and clearing the Walls stack ask first.
    private func armGuard(_ unsaved: Bool) {
        WallsLeaveGuard.armBack(guardToken, unsaved ? { leave(then: nil) } : nil, walls: true)
        WallsLeaveGuard.ask = unsaved ? { then in leave(then: then) } : nil
    }

    /// Leaves the editor (back, or `then`), asking first while the panel has unsaved changes.
    private func leave(then: (() -> Void)?) {
        if model?.hasChanges == true {
            leaving = then
            asksToLeave = true
        } else if let then {
            then()
        } else {
            dismiss()
        }
    }

    private func loadWall() async {
        guard let dataSource else {
            failure = "Sign in to edit holds."
            return
        }
        do {
            let loaded = try await dataSource.wall(wallId)
            data = loaded
            panels = WallPanelGrid(wall: loaded.wall, holds: loaded.holds).panels.filter { $0.id != nil && !$0.isOutdated }
            if model == nil, let first = panels.first {
                open(first)
            } else if panels.isEmpty {
                failure = "This wall has no panel photo to edit holds on."
            }
        } catch {
            failure = WallListModel.message(for: error)
        }
    }

    private func reopenAfterCrop() {
        guard cropChanged, let panelId = model?.panelId else {
            return
        }
        cropChanged = false
        Task { await reopen(panelId) }
    }

    /// After a crop the panel has a new photo: the wall is read again and the panel opened afresh.
    private func reopen(_ panelId: UUID) async {
        await loadWall()
        if let panel = panels.first(where: { $0.id == panelId }) {
            open(panel)
        }
    }

    private func open(_ panel: WallPanel) {
        guard let panelId = panel.id, let source = holdSource else {
            return
        }
        isAdding = false
        tools = DebugLaunch.usesWallFixtures ? nil : instances.client.map { HoldToolsModel(wallId: wallId, client: $0) }
        let next = HoldEditorModel(panelId: panelId, source: source)
        model = next
        Task { await next.load() }
    }

    private var holdSource: PanelHoldSource? {
        if DebugLaunch.usesWallFixtures, let data {
            return .fixture(data)
        }
        return instances.client.map { PanelHoldSource.instance($0, wallId: wallId) }
    }
}
