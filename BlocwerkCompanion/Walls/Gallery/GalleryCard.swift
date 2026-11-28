import SwiftUI

/// The wall's gallery, below the wall's details: its snapshots newest first, 24 at a time; a tap opens the lightbox.
/// Without a gallery document (an instance that has none) the card stays away.
struct GalleryCard: View {
    let wallId: UUID

    @Environment(\.wallDataSource) private var source
    @State private var model = GalleryModel()
    @State private var opened: Int? = DebugLaunch.opensGallery ? 0 : nil

    private let columns = Array(repeating: GridItem(.flexible(), spacing: BWSpace.m), count: 3)

    var body: some View {
        // A stack, not a Group: a Group with nothing in it takes no `.task` (it is never on screen to start it).
        VStack(spacing: 0) {
            switch model.state {
            case .loaded(let document) where document != nil:
                card
            case .failed(let message):
                failed(message)
            default:
                EmptyView()
            }
        }
        .task(id: source?.cacheIdentity) { await model.load(wallId, from: source) }
        .fullScreenCover(item: Binding(get: { opened.map(OpenedImage.init) }, set: { opened = $0?.index })) { start in
            GalleryLightbox(wallId: wallId, images: model.images, start: start.index)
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

    private var card: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            HStack(alignment: .firstTextBaseline) {
                Text("Gallery")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Text(GalleryFormat.countText(model.images.count))
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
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
                if model.hasMore {
                    Button("Load more") { model.showMore() }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                }
            }
        }
        .bwCard(padding: BWSpace.xxl)
    }
}
