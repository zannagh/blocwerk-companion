import SwiftUI

/// One training project, as the web's page: the photo and its facts, the name and source statement while a draft, the
/// versions, deleting it, and labelling its holds and areas with Confirm.
struct WallTrainingProjectView: View {
    let service: any WallTrainingService

    @State private var model: WallTrainingProjectModel
    @State private var labels: TrainingLabelModel
    @State private var title = ""
    @State private var asksToDelete = false
    @State private var asksToLeave = false
    /// Where "Discard & leave" goes: back (nil), or what the Tools tab asked for.
    @State private var leaving: (() -> Void)?
    /// This page's token for the shared swipe-back guard.
    @State private var guardToken = UUID()
    @Environment(\.dismiss) private var dismiss
    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    init(id: UUID, isEnabled: Bool, needsNotice: Bool = false, service: any WallTrainingService) {
        self.service = service
        _model = State(initialValue: WallTrainingProjectModel(
            id: id, isEnabled: isEnabled, needsNotice: needsNotice, service: service))
        _labels = State(initialValue: TrainingLabelModel(projectId: id, service: service, isReadOnly: needsNotice))
    }

    var body: some View {
        BWPage {
            if let project = model.project {
                content(project)
            } else if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .disabled(model.isBusy)
        .task {
            await model.load()
            title = model.project?.title ?? ""
        }
        .onChange(of: model.isDeleted) { _, deleted in
            if deleted {
                dismiss()
            }
        }
        // With unsaved holds or areas the swipe back asks first, as the wall hold editor does.
        .onChange(of: labels.hasUnsaved, initial: true) { _, unsaved in armGuard(unsaved) }
        .onAppear { armGuard(labels.hasUnsaved) }
        .onDisappear {
            WallsLeaveGuard.releaseBack(guardToken)
            ToolsLeaveGuard.ask = nil
        }
        .confirmationDialog(TrainingText.leaveQuestion, isPresented: $asksToLeave, titleVisibility: .visible) {
            Button("Discard & leave", role: .destructive) {
                armGuard(false)
                if let leaving {
                    self.leaving = nil
                    leaving()
                } else {
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog(TrainingText.deleteQuestion, isPresented: $asksToDelete, titleVisibility: .visible) {
            Button("Yes, delete it", role: .destructive) { Task { await model.delete() } }
            Button("Cancel", role: .cancel) {}
        }
    }

    @ViewBuilder
    private func content(_ project: TrainingProject) -> some View {
        BWPageTitle(project.title)
        Text(project.facts).bwFont(.small).foregroundStyle(.bwTextSecondary)
        notices(project)
        if !project.isWithdrawn, labels.showsFallback {
            fallback(project)
        }
        if !project.isWithdrawn {
            TrainingLabelEditor(model: labels) {
                await model.load()
                await labels.load()
            }
                .id(project.state)
        }
        if model.isEditable {
            BWCard(title: "Name") {
                TextField("Name", text: $title).textFieldStyle(.roundedBorder)
                Button("Save name") { Task { await model.rename(title) } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || title.count > 200)
            }
            TrainingRightsForm(project: project) { rights in Task { await model.saveRights(rights) } }
        }
        TrainingVersionsSection(model: model)
        BWCard(title: "Delete") {
            Text(TrainingText.deleteHint).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Button("Delete project", role: .destructive) { asksToDelete = true }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    @ViewBuilder
    private func notices(_ project: TrainingProject) -> some View {
        if let notice = model.notice {
            BWNotice(text: notice, kind: .success)
        }
        if let failure = model.failure {
            BWNotice(text: failure, kind: .danger)
        }
        if project.blurry {
            BWNotice(text: TrainingText.blurry, kind: .warning)
        }
        ForEach(project.similar) { other in
            BWNotice(text: "Similar to your project \(other.title).", kind: .info)
        }
        if !model.isEnabled {
            BWNotice(text: TrainingText.switchedOffProject, kind: .info)
        } else if model.needsNotice {
            BWNotice(text: TrainingText.noticeFirstProject, kind: .info)
        }
    }

    /// The photo and the web's editor, while the app's editor cannot be offered (an older instance) or the holds are
    /// still being detected.
    private func fallback(_ project: TrainingProject) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            TrainingPreview(id: project.id, service: service)
                .clipShape(.rect(cornerRadius: BWRadius.card))
            Button("Label on the web", systemImage: "safari") {
                if let url = instances.pageURL("/wall-training/\(WallPaths.id(project.id))") {
                    openURL(url)
                }
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }

    private func armGuard(_ unsaved: Bool) {
        WallsLeaveGuard.armBack(guardToken, unsaved ? { leaving = nil; asksToLeave = true } : nil)
        ToolsLeaveGuard.ask = unsaved ? { then in leaving = then; asksToLeave = true } : nil
    }
}
