import SwiftUI

/// The wall's gallery, below the wall's details: its snapshots newest first, 24 at a time; a tap opens the lightbox.
/// Without a gallery document (an instance that has none) the card stays away.
struct GalleryCard: View {
    let wallId: UUID
    /// Admins add and delete photos.
    var isAdmin = false

    @Environment(\.wallDataSource) private var source
    @Environment(UploadCenter.self) private var uploads
    @Environment(InstanceStore.self) private var instances
    @State private var notice: String?
    @Environment(ModerationStore.self) private var moderation
    @State private var model = GalleryModel()
    @State private var earlier: EarlierPhotosModel
    @State private var opened: Int? = DebugLaunch.opensGallery ? 0 : nil

    init(wallId: UUID, isAdmin: Bool = false) {
        self.wallId = wallId
        self.isAdmin = isAdmin
        _earlier = State(initialValue: EarlierPhotosModel(wallId: wallId))
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: BWSpace.m), count: 3)

    var body: some View {
        // A stack, not a Group: a Group with nothing in it takes no `.task` (it is never on screen to start it).
        VStack(spacing: 0) {
            switch model.state {
            case .loaded(let document) where document != nil:
                card
            case .failed(let message):
                failed(message)
            case .loading:
                Text("Loading images...")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.xl)
            default:
                EmptyView()
            }
        }
        // Reloads when an upload of this iPhone was stored.
        .task(id: "\(source?.cacheIdentity ?? "")#\(uploads.storedCount)") { await model.load(wallId, from: source) }
        .bwToast($notice)
        .onChange(of: moderation.reported, initial: true) { _, reported in model.hidden = reported }
        .fullScreenCover(item: Binding(get: { opened.map(OpenedImage.init) }, set: { opened = $0?.index })) { start in
            GalleryLightbox(
                wallId: wallId, images: model.images, start: start.index, canDelete: isAdmin, onDelete: { await delete($0) },
                earlier: isAdmin ? earlier : nil, onRemoved: removed)
                // Read when a photo is opened, not with the gallery: most visits open none.
                .task {
                    if isAdmin {
                        await earlier.load(from: EarlierPhotoServices.current(instances: instances))
                    }
                }
        }
    }

    private func failed(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Gallery").bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
            Text(message).bwFont(.small).foregroundStyle(.bwTextSecondary)
            Button("Try again") { Task { await model.load(wallId, from: source) } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
        .bwCard(padding: BWSpace.xxl)
    }

    private func delete(_ image: GalleryDocumentImage) async {
        do {
            try await GalleryWriteServices.current(instances: instances)?.deletePhoto(wallId: wallId, imageId: image.id)
            opened = nil
            model.remove(image.id)
        } catch {
            notice = GalleryWriteServices.message(for: error, what: "photo")
        }
    }

    private func removed(_ photo: EarlierPhoto) {
        opened = nil
        if let sha = photo.sha {
            Task { await model.remove(sha: sha, wallId, from: source) }
        }
        if let note = earlier.note {
            AccessibilityNotification.Announcement(note).post()
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            HStack(alignment: .firstTextBaseline) {
                Text("Gallery")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                if isAdmin {
                    AddPhotoButton(wallId: wallId)
                }
                Text(GalleryFormat.countText(model.images.count))
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            UploadListView(wallId: wallId, photosOnly: true)
            if let note = earlier.note {
                BWNotice(text: note, kind: .info)
            }
            if model.images.isEmpty {
                Text("No images yet.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.xl)
            } else {
                LazyVGrid(columns: columns, spacing: BWSpace.m) {
                    ForEach(Array(model.shown.enumerated()), id: \.element.id) { index, image in
                        Button { opened = index } label: { GalleryThumb(wallId: wallId, image: image) }
                            .buttonStyle(.plain)
                    }
                }
                if let failure = model.moreFailure {
                    Text(failure).bwFont(.small).foregroundStyle(.bwDangerText)
                }
                if model.hasMore {
                    Button("Load more") { Task { await model.showMore(wallId, from: source) } }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                        .disabled(model.loadingMore)
                }
            }
        }
        .bwCard(padding: BWSpace.xxl)
    }
}
