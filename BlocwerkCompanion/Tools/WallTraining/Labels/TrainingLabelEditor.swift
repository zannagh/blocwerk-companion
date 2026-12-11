import SwiftUI

/// Labelling a training photo, as the web's editor: while the holds are detected a waiting note (read again every few
/// seconds), after a failure "Detect again"; then the Holds and Areas tabs over the photo, the save bar, and Confirm.
struct TrainingLabelEditor: View {
    let model: TrainingLabelModel
    /// The project was confirmed: the page reads it again.
    let confirmed: () async -> Void

    @State private var tab = TrainingEditorTab.holds

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            if let draft = model.draft {
                if draft.isDetecting {
                    BWNotice(text: "Detecting holds. This can take a minute; you may leave the page meanwhile.", kind: .info)
                } else {
                    editor(draft)
                }
            } else if let failure = model.failure {
                // No draft to show: an instance without the app's labelling routes, or the project is gone.
                BWNotice(text: failure, kind: .info)
            } else {
                BWLoadingText()
            }
        }
        .task(id: model.projectId) { await model.load() }
        .task(id: model.draft?.isDetecting == true) {
            while model.draft?.isDetecting == true, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                await model.load()
            }
        }
    }

    @ViewBuilder
    private func editor(_ draft: TrainingDraft) -> some View {
        if draft.detectionFailed {
            BWNotice(text: draft.detectionError ?? "The holds could not be detected. Mark them by hand.", kind: .warning)
            if draft.canRetry {
                Button("Detect again") { Task { await model.detectAgain() } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        messages
        Picker("Part", selection: $tab) {
            ForEach(TrainingEditorTab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        TrainingLabelCanvas(model: model, tab: tab)
        Group {
            if tab == .holds {
                holdsPart
            } else {
                TrainingAreasPanel(model: model)
            }
        }
        // While a save is read back, nothing is edited (it would be lost).
        .disabled(model.isSaving)
        if model.editable {
            TrainingConfirmPanel(labels: model, changed: confirmed)
        }
    }

    @ViewBuilder
    private var messages: some View {
        if let notice = model.notice {
            BWNotice(text: notice, kind: .success)
        }
        if let failure = model.failure {
            BWNotice(text: failure, kind: .danger)
        }
        if model.isStale {
            Button("Load the newest labels") { Task { await model.load() } }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
        }
    }

    @ViewBuilder
    private var holdsPart: some View {
        Text("\(model.holds.count) holds. Fix their outlines and colours, add the ones the detector missed, delete what is not a hold.")
            .bwFont(.small).foregroundStyle(.bwTextSecondary)
        if model.editable {
            FlowRow(spacing: BWSpace.m) {
                Button(model.isAdding ? "Cancel adding" : "Add a hold", systemImage: model.isAdding ? "xmark" : "plus.circle") {
                    model.isAdding.toggle()
                    model.selectedId = nil
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                Button("Previous") { model.step(-1) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                Button("Next not checked") { model.step(1) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
            if let hold = model.selected {
                TrainingHoldInspector(hold: hold, model: model)
            } else {
                Text(model.isAdding ? "Tap the photo where the new hold is." : "Tap a hold to change it.")
                    .bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            saveBar
        }
    }

    @ViewBuilder
    private var saveBar: some View {
        let count = model.changes.count
        if count > 0 {
            HStack(spacing: BWSpace.m) {
                Button("Discard") { model.discard() }
                    .buttonStyle(BWSecondaryButtonStyle())
                Button(model.isSaving ? "Saving..." : count == 1 ? "Save 1 change" : "Save \(count) changes") { Task { await model.save() } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
        }
    }
}
