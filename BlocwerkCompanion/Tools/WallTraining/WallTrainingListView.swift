import PhotosUI
import SwiftUI

/// "Wall Training", as the web's page: a new photo from the library while switched on, the quota, and the projects.
struct WallTrainingListView: View {
    let service: any WallTrainingService

    @State private var model: WallTrainingListModel
    @State private var picked: PhotosPickerItem?
    @State private var opened: TrainingItem?

    init(service: any WallTrainingService) {
        self.service = service
        _model = State(initialValue: WallTrainingListModel(service: service))
    }

    var body: some View {
        BWPage {
            BWPageTitle(TrainingText.title)
            if let overview = model.overview {
                content(overview)
            } else if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .task { await model.load() }
        // Not a task on `picked`: clearing it would cancel the upload under way.
        .onChange(of: picked) { _, item in
            guard let item else {
                return
            }
            picked = nil
            Task { await upload(item) }
        }
        .navigationDestination(item: $opened) { item in
            WallTrainingProjectView(id: item.id, isEnabled: model.overview?.enabled == true, service: service)
                .toolbarVisibility(.hidden, for: .navigationBar)
                .systemSwipeBack()
                .onDisappear { Task { await model.load() } }
        }
    }

    @ViewBuilder
    private func content(_ overview: TrainingOverview) -> some View {
        if !overview.visible {
            Text(TrainingText.notEnabled).bwFont(.secondary).foregroundStyle(.bwText)
        } else {
            Text(TrainingText.intro).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            if let failure = model.failure {
                BWNotice(text: failure, kind: .danger)
            }
            if overview.enabled {
                newPhoto
            } else {
                BWNotice(text: TrainingText.switchedOff, kind: .info)
            }
            if let usage = overview.usage {
                Text(usage.text).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            ForEach(overview.projects) { row($0) }
        }
    }

    private var newPhoto: some View {
        BWCard(title: "New photo") {
            Text(TrainingText.newPhotoHint).bwFont(.small).foregroundStyle(.bwTextSecondary)
            PhotosPicker(selection: $picked, matching: .images) {
                Label(model.isUploading ? "Uploading…" : "Choose a photo", systemImage: "photo.badge.plus")
            }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .disabled(!model.canUpload)
        }
    }

    private func row(_ item: TrainingItem) -> some View {
        Button { opened = item } label: {
            HStack(spacing: BWSpace.l) {
                TrainingPreview(id: item.id, service: service)
                    .frame(width: 64, height: 48)
                    .clipShape(.rect(cornerRadius: BWRadius.sm))
                VStack(alignment: .leading, spacing: BWSpace.xs) {
                    Text(item.title).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                    Text(item.state).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .bwCard(padding: BWSpace.l)
    }

    /// Sends the picked photo and opens the new project.
    private func upload(_ item: PhotosPickerItem) async {
        if let id = await model.uploadPicked({ try await item.loadTransferable(type: Data.self) }),
           let project = model.overview?.projects.first(where: { $0.id == id }) {
            opened = project
        }
    }
}
