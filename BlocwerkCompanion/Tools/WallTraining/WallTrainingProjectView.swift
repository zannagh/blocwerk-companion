import SwiftUI

/// One training project, as the web's page: the photo and its facts, the name and source statement while a draft, the
/// versions, deleting it, and labelling its holds and areas with Confirm.
struct WallTrainingProjectView: View {
    let service: any WallTrainingService

    @State private var model: WallTrainingProjectModel
    @State private var labels: TrainingLabelModel
    @State private var title = ""
    @State private var asksToDelete = false
    @Environment(\.dismiss) private var dismiss

    init(id: UUID, isEnabled: Bool, service: any WallTrainingService) {
        self.service = service
        _model = State(initialValue: WallTrainingProjectModel(id: id, isEnabled: isEnabled, service: service))
        _labels = State(initialValue: TrainingLabelModel(projectId: id, service: service))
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
        }
    }
}
