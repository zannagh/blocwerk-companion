import SwiftUI

/// Labelling a training photo, as the web's editor: while the holds are detected a waiting note (read again every few
/// seconds), after a failure "Detect again"; then the Holds and Areas tabs over the photo, the save bar, and Finish.
struct TrainingLabelEditor: View {
    let model: TrainingLabelModel
    /// What Finish asks about.
    let project: TrainingProject?
    /// The project was confirmed: the page reads it again.
    let confirmed: () async -> Void

    @State private var tab = TrainingEditorTab.holds
    @State private var opening: TrainingEditorOpening?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            if let draft = model.draft {
                // A failed search is the editor's to show, which can start it again.
                if draft.isDetecting || (model.isWatched && !draft.detectionFailed) {
                    detecting(draft)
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
        // The editor saved on its own: the canvas, the areas' stamp and Confirm are read again.
        .fullScreenCover(item: $opening, onDismiss: { Task { await model.load() } }) { opening in
            TrainingHoldEditorPage(projectId: model.projectId, service: model.service, highlight: opening.highlight)
        }
        .task(id: model.draft?.isDetecting == true) {
            while model.draft?.isDetecting == true, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                await model.load()
            }
        }
    }

    private func detecting(_ draft: TrainingDraft) -> some View {
        let (service, id) = (model.service, model.projectId)
        return RecognitionWatch(
            load: { (try? await service.preview(id)).flatMap(UIImage.init(data:)) },
            ask: { try await service.recognition(id, attempt: $0, since: $1) },
            mayEdit: draft.editable,
            ways: RecognitionWays(
                goOn: .init(title: "Look it over") { leaveSearch(edits: false) },
                anotherPhoto: .init(title: "Use another photo") { dismiss() },
                withoutHolds: .init(title: "Add holds by hand") { leaveSearch(edits: true) }),
            watched: { model.isWatched = $0 }
        ) {
            BWNotice(text: "Detecting holds. This can take a minute; you may leave the page meanwhile.", kind: .info)
        }
        .onDisappear { model.isWatched = false }
    }

    /// On from the end of the search: the labels may not have been read again yet.
    private func leaveSearch(edits: Bool) {
        Task {
            await model.load()
            model.isWatched = false
            if edits, model.editable {
                opening = .edit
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
        if model.editable, let project {
            WallTrainingFinishCard(project: project, labels: model, changed: confirmed, markPeople: markPeople)
        }
    }

    private func markPeople() {
        tab = .areas
        model.drawKind = .ignore
        model.drawReason = .person
        model.notice = "Drag over each person, then save the areas."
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
        // Instructions only where the holds can be changed.
        Text(model.editable
            ? "\(model.holds.count) holds. Fix their outlines and colours, add the ones the detector missed, delete what is not a hold."
            : "\(model.holds.count) holds.")
            .bwFont(.small).foregroundStyle(.bwTextSecondary)
        if model.editable {
            notChecked
            Button("Edit the holds") { opening = .edit }
                .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                .disabled(model.areasChanged)
            if model.areasChanged {
                Text("Save or remove the drawn areas first.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
    }

    @ViewBuilder
    private var notChecked: some View {
        let count = model.draft?.unchecked.count ?? 0
        if count > 0 {
            HStack(spacing: BWSpace.m) {
                Text("\(count) not checked yet").bwFont(.secondary).foregroundStyle(.bwText)
                Spacer()
                Button("Show them") { opening = .unchecked }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(model.areasChanged)
            }
        }
    }
}
