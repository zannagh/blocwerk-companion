import SwiftUI

/// The hold editor on a training photo's labels, full screen: the wall editor's bars and work area over the labels
/// (`TrainingHoldEditing`). Closing with unsaved changes asks first.
struct TrainingHoldEditorPage: View {
    private let projectId: UUID
    private let service: any WallTrainingService
    private let highlight: HighlightKey?

    @State private var editing: TrainingHoldEditing
    @State private var photo: UIImage?
    @State private var isPhotoMissing = false
    @State private var asksToLeave = false
    @Environment(\.dismiss) private var dismiss

    init(projectId: UUID, service: any WallTrainingService, highlight: HighlightKey? = nil) {
        self.projectId = projectId
        self.service = service
        self.highlight = highlight
        _editing = State(initialValue: TrainingHoldEditing(projectId: projectId, service: service))
    }

    private var model: HoldEditorModel? {
        editing.session?.model
    }

    var body: some View {
        VStack(spacing: 0) {
            HoldEditorTopBar(session: editing.session, panels: [], close: leave, show: { _ in })
            newest
            workArea
            if let session = editing.session {
                if session.carded == nil {
                    HoldEditorOptionsRow(session: session).disabled(session.isLocked)
                }
                HoldEditorToolBar(session: session).disabled(session.isLocked)
            }
        }
        .background(.bwBg)
        .accessibilityAction(.escape) { leave() }
        .confirmationDialog(HoldEditorText.leaveQuestion, isPresented: $asksToLeave, titleVisibility: .visible) {
            Button("Discard & leave", role: .destructive) {
                model?.discard()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
        .task {
            await editing.open()
            if let highlight {
                editing.session?.show(highlight)
            }
            photo = (try? await service.preview(projectId)).flatMap(UIImage.init(data:))
            isPhotoMissing = photo == nil
        }
        // Discarded after a save without an answer: the newest labels are read, until the instance answers.
        .task(id: model?.needsReading) {
            while model?.needsReading == true, !Task.isCancelled, await editing.readAfterDiscard() {
                try? await Task.sleep(for: .seconds(model?.needsReading == true ? 10 : 0))
            }
        }
    }

    /// After a 409 the only way on; also why it failed.
    @ViewBuilder
    private var newest: some View {
        if editing.holder?.isStale == true {
            VStack(spacing: BWSpace.s) {
                if let failure = editing.failure {
                    BWNotice(text: failure, kind: .danger)
                }
                Button("Load the newest labels") { Task { await editing.loadNewest() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    .disabled(model?.isSaving == true || editing.session?.isToolBusy == true)
            }
            .padding(BWSpace.m)
        }
    }

    @ViewBuilder
    private var workArea: some View {
        if let session = editing.session, let photo {
            HoldEditorWorkArea(source: .given(photo), session: session)
                .disabled(session.isLocked)
                // Newer labels start over: their own stage and zoom.
                .id(ObjectIdentifier(session))
        } else {
            Group {
                if let failure = editing.failure ?? (isPhotoMissing ? TrainingText.photoNotLoaded : nil) {
                    BWNotice(text: failure, kind: .danger).padding(BWSpace.xl)
                } else {
                    BWLoadingText()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func leave() {
        if model?.hasChanges == true {
            asksToLeave = true
        } else {
            dismiss()
        }
    }
}
