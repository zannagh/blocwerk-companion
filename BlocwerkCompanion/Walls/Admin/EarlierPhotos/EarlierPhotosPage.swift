import SwiftUI

/// Every photo an update has replaced, under that update; a tap asks whether to remove it for good.
struct EarlierPhotosPage: View {
    let model: EarlierPhotosModel

    @Environment(InstanceStore.self) private var instances
    @Environment(\.wallDataSource) private var source

    var body: some View {
        BWPage {
            BWBackTitle(title: "Earlier photos")
            Text(EarlierPhotoText.about)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            if model.readFailed {
                BWNotice(text: "The earlier photos could not be loaded. Try again.", kind: .danger)
                Button("Try again") { Task { await model.load(from: service) } }
                    .buttonStyle(.bwSecondary)
            }
            if let note = model.note {
                BWNotice(text: note, kind: .info)
            }
            if model.isNotOffered {
                BWEmptyState(message: "Only the wall's admins can see its earlier photos.")
            } else if model.photos == nil, !model.readFailed {
                BWLoadingText()
            }
            if model.photos?.isEmpty == true {
                BWEmptyState(message: "No update has replaced a photo of this wall yet.")
            }
            ForEach(model.updates, id: \.first?.replacedBy) { photos in
                update(photos)
            }
        }
        .bwTopBar()
        .disabled(model.isAsking)
        .task { await model.load(from: service) }
        .refreshable { await model.load(from: service) }
        .sheet(item: Binding(get: { model.asked }, set: { if $0 == nil { model.dismiss() } })) { photo in
            EarlierPhotoQuestion(wallId: model.wallId, photo: photo, model: model) {
                Task { await model.remove(with: service, forget: forgetCopies) }
            }
        }
        .onChange(of: model.note) { _, note in
            if let note {
                AccessibilityNotification.Announcement(note).post()
            }
        }
    }

    private func update(_ photos: [EarlierPhoto]) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let until = photos.first?.until {
                Text("Until \(EarlierPhotoText.day(until))")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: BWSpace.m, alignment: .top)], spacing: BWSpace.m) {
                ForEach(photos) { photo in
                    EarlierPhotoTile(wallId: model.wallId, photo: photo) { Task { await model.ask(photo, with: service) } }
                }
            }
        }
    }

    /// Reading the wall again drops every copy of the photos its index names as removed (`RemovedPhotos`).
    private func forgetCopies() async {
        _ = try? await source?.wall(model.wallId)
    }

    private var service: (any EarlierPhotoService)? {
        EarlierPhotoServices.current(instances: instances)
    }
}
