import PhotosUI
import SwiftUI

/// "Wall Training", as the web's page: a new photo from the library while switched on, the quota, and the projects.
struct WallTrainingListView: View {
    let service: any WallTrainingService

    @State private var model: WallTrainingListModel
    @State private var picked: PhotosPickerItem?
    @State private var opened: TrainingItem?
    @State private var showsNotice = false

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
                Button("Try again") { Task { await appear() } }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            } else {
                BWLoadingText()
            }
        }
        .bwTopBar()
        .task { await appear() }
        .sheet(isPresented: $showsNotice) { TrainingNoticeSheet(model: model) }
        // Not a task on `picked`: clearing it would cancel the upload under way.
        .onChange(of: picked) { _, item in
            guard let item else {
                return
            }
            picked = nil
            Task { await upload(item) }
        }
        .navigationDestination(item: $opened) { item in
            WallTrainingProjectView(
                id: item.id, isEnabled: model.overview?.enabled == true, needsNotice: model.notice != nil, service: service)
                .toolbarVisibility(.hidden, for: .navigationBar)
                .systemSwipeBack()
                .onDisappear { Task { await model.load() } }
        }
    }

    private func appear() async {
        await model.load()
        // Asked once per visit; after "Not now" the card in the place of "New photo" opens it.
        if !Task.isCancelled, model.asksForNotice() {
            showsNotice = true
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
            if model.notice != nil {
                noticeCard
            } else if overview.enabled {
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

    private var noticeCard: some View {
        BWCard(title: "Before your first photo") {
            Text(TrainingText.noticeFirst).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Button("Read the notice") { showsNotice = true }
                .buttonStyle(BWPrimaryButtonStyle(compact: true))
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
                    Text(item.stageText).bwFont(.small).foregroundStyle(.bwTextSecondary)
                    ForEach([item.noteText, item.reasonText].compactMap(\.self), id: \.self) { line in
                        Text(line).bwFont(.small).foregroundStyle(.bwText).multilineTextAlignment(.leading)
                    }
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
        } else if model.notice != nil {
            showsNotice = true
        }
    }
}
