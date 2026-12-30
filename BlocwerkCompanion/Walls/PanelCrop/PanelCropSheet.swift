import SwiftUI

/// "Crop panel photo" for a wall admin: the box on the photo, what it keeps and cuts, Save crop (asking first when it
/// cuts holds), Reset and Undo crop. Closing without saving changes nothing.
struct PanelCropSheet: View {
    let wallId: UUID
    let sha: String?
    let holds: [EditedHold]
    /// Called as soon as a crop or undo is saved, so the editor reads the panel again however the sheet closes.
    let changed: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var model: PanelCropModel

    init(wallId: UUID, panelId: UUID, sha: String?, holds: [EditedHold], client: APIClient, changed: @escaping () -> Void) {
        self.wallId = wallId
        self.sha = sha
        self.holds = holds
        self.changed = changed
        _model = State(initialValue: PanelCropModel(wallId: wallId, panelId: panelId, client: client))
    }

    var body: some View {
        NavigationStack {
            BWPage {
                BWPageTitle("Crop panel photo")
                if let done = model.done {
                    BWNotice(text: done, kind: .success)
                    Button("Done") { dismiss() }.buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                } else {
                    editor
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .accessibilityAction(.escape) { dismiss() }
        .disabled(model.isBusy)
        // A swipe down while a crop or undo is saved would miss its answer (and the editor's reload).
        .interactiveDismissDisabled(model.isBusy)
        .task { await model.load() }
        .onChange(of: model.changed) { _, saved in
            if saved {
                changed()
            }
        }
    }

    @ViewBuilder
    private var editor: some View {
        let cut = model.cut(holds)
        Text(PanelCropText.hint).bwFont(.small).foregroundStyle(.bwTextSecondary)
        WallPhoto(wallId: wallId, sha: sha, widths: WallPhotoWidths.card) { photo in
            Image(uiImage: photo).resizable().scaledToFit()
                .overlay {
                    PanelCropBox(rect: $model.rect, holds: holds, cut: cut)
                        .allowsHitTesting(model.warned == nil)
                }
        }
        .clipShape(.rect(cornerRadius: BWRadius.small))
        Text(PanelCropText.status(model.rect, cut: cut.count)).bwFont(.small).foregroundStyle(cut.isEmpty ? Color.bwTextSecondary : .bwDangerText)
        if let error = model.error {
            BWNotice(text: error, kind: .danger)
        }
        if let preview = model.confirm {
            confirmation(preview)
        } else if model.confirmsUndo, let state = model.state {
            BWNotice(text: PanelCropText.undoQuestion(state), kind: .warning)
            Text(PanelCropText.undoHint).bwFont(.small).foregroundStyle(.bwTextSecondary)
            HStack {
                Button("Cancel") { model.confirmsUndo = false }.buttonStyle(BWSecondaryButtonStyle())
                Button("Undo crop") { Task { await model.undo() } }.buttonStyle(BWDangerButtonStyle(fullWidth: true))
            }
        } else {
            if model.state?.takesTrainingPhotoBack == true {
                Text("Saving a crop takes back the training photo made from this picture.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            actions
        }
    }

    private func confirmation(_ preview: PanelCropPreview) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            BWNotice(text: PanelCropText.confirmQuestion(preview), kind: .warning)
            Text(PanelCropText.confirmBoulders(preview)).bwFont(.small).foregroundStyle(.bwTextSecondary)
            ForEach(preview.boulders) { boulder in
                Text([boulder.name, boulder.grade, boulder.isActive ? nil : "already historic"].compactMap(\.self).joined(separator: " · "))
                    .bwFont(.secondary).foregroundStyle(.bwText)
            }
            HStack {
                Button("Cancel") { model.cancelConfirm() }.buttonStyle(BWSecondaryButtonStyle())
                Button("Crop anyway") { Task { await model.cropAnyway() } }.buttonStyle(BWDangerButtonStyle(fullWidth: true))
            }
        }
    }

    private var actions: some View {
        HStack(spacing: BWSpace.m) {
            if model.state?.isCropped == true {
                Button("Undo crop") { model.confirmsUndo = true }.buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
            Button("Reset") { model.rect = .full }.buttonStyle(BWSecondaryButtonStyle(compact: true))
            Button("Save crop") { Task { await model.save() } }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(model.rect.isFull || model.state == nil)
        }
    }
}
