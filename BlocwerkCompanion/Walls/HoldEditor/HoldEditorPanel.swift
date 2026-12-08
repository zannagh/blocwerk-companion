import SwiftUI

/// One panel in the hold editor: the photo with its holds, the picked hold's settings, and the save bar.
struct HoldEditorPanel: View {
    let wallId: UUID
    let panel: WallPanel
    let model: HoldEditorModel
    @Binding var isAdding: Bool
    /// The merge and split tools; nil where they cannot be used (the fixtures).
    var tools: HoldToolsModel?
    /// Opens the crop tool; nil for who may not crop.
    var crop: (() -> Void)?
    /// Opens the re-detect review; nil where it cannot run (the fixtures).
    var redetect: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            if let notice = model.notice {
                BWNotice(text: notice, kind: .success)
            }
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            HoldEditorCanvas(wallId: wallId, sha: panel.sha, model: model, isAdding: $isAdding, tools: tools)
                .clipShape(.rect(cornerRadius: BWRadius.card))
            if let tools {
                HoldToolsPanel(tools: tools, hasUnsavedChanges: model.hasChanges) { await model.load() }
            }
            toolRow
            if let tools, tools.step != .idle {
                // The tool's own panel above asks the next step; the holds wait until it is done or cancelled.
                EmptyView()
            } else if let hold = model.selected {
                HoldInspector(hold: hold, model: model, tools: tools)
            } else {
                Text(isAdding ? "Tap the photo where the new hold is."
                     : model.selectionGone ? HoldEditorText.selectionGone : "Tap a hold to change it.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            saveBar
        }
        .disabled(model.isSaving)
    }

    private var toolRow: some View {
        FlowRow(spacing: BWSpace.m) {
            Button(isAdding ? "Cancel adding" : "Add a hold", systemImage: isAdding ? "xmark" : "plus.circle") {
                isAdding.toggle()
                model.selectedId = nil
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            .disabled(tools.map { $0.step != .idle } ?? false)
            if let redetect {
                Button("Re-detect", systemImage: "wand.and.stars") { redetect() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(model.hasChanges || (tools.map { $0.step != .idle } ?? false))
            }
            if let crop {
                Button("Crop photo", systemImage: "crop") { crop() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(model.hasChanges || (tools.map { $0.step != .idle } ?? false))
            }
            Text("\(model.holds.count) holds").bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }

    @ViewBuilder
    private var saveBar: some View {
        let count = model.batch.count
        if count > 0 {
            HStack(spacing: BWSpace.m) {
                Button("Discard") { model.discard() }
                    .buttonStyle(BWSecondaryButtonStyle())
                Button(model.isSaving ? "Saving..." : HoldEditorText.saveLabel(count)) { Task { await model.save() } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
        }
    }
}
