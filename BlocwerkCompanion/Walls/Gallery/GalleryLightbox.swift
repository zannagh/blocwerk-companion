import SwiftUI

/// The gallery's lightbox: one image at a time, full screen, with close and the swipe to the next or previous one
/// (the web has arrows). Pinch or double-tap zooms.
struct GalleryLightbox: View {
    let wallId: UUID
    let images: [GalleryDocumentImage]
    var canDelete = false
    var onDelete: ((GalleryDocumentImage) async -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPublicWall) private var isPublicWall
    @State private var index: Int
    @State private var confirmsDelete = false

    /// Opens on the image that was tapped.
    init(
        wallId: UUID, images: [GalleryDocumentImage], start: Int, canDelete: Bool = false,
        onDelete: ((GalleryDocumentImage) async -> Void)? = nil
    ) {
        self.wallId = wallId
        self.images = images
        self.canDelete = canDelete
        self.onDelete = onDelete
        _index = State(initialValue: min(max(start, 0), max(images.count - 1, 0)))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TabView(selection: $index) {
                ForEach(Array(images.enumerated()), id: \.element.id) { position, image in
                    // Only the page on screen and its neighbours hold a photo; the rest are empty until swiped near.
                    LightboxPage(wallId: wallId, image: image, isNear: abs(position - index) <= 1).tag(position)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
        }
        .overlay(alignment: .top) { bar }
        .overlay(alignment: .bottom) { footer }
        .preferredColorScheme(.dark)
        // A cover cannot present from the page below it: the report sheet comes from here.
        .moderationPresenter()
        .confirmationDialog("Delete this photo?", isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let current, let onDelete {
                    Task { await onDelete(current) }
                }
            }
        } message: {
            Text("It is removed from the wall's gallery for everyone.")
        }
    }

    private var current: GalleryDocumentImage? {
        images.indices.contains(index) ? images[index] : nil
    }

    private var bar: some View {
        HStack {
            Text(current?.title ?? "")
                .bwFont(.navTitle)
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer()
            // Only uploaded snapshots are gallery photos to report; the wall's own photos belong to its boulders. The
            // gallery does not say who uploaded a snapshot: the instance refuses a report of one's own with a sentence.
            if !isPublicWall, let current, current.kind == .uploaded {
                ModerationMenu(target: ReportTarget(kind: .galleryImage, targetId: current.id, wallId: wallId), tint: .white)
            }
            // Only uploaded snapshots can be deleted, as on the web.
            if canDelete, current?.kind == .uploaded {
                Button("Delete photo", systemImage: "trash") { confirmsDelete = true }
                    .buttonStyle(BWIconButtonStyle(color: .white))
            }
            Button("Close", systemImage: "xmark") { dismiss() }
                .buttonStyle(BWIconButtonStyle(color: .white))
        }
        .padding(.horizontal, BWSpace.xxl)
        .padding(.vertical, BWSpace.m)
        .background(.black.opacity(0.45))
    }

    @ViewBuilder
    private var footer: some View {
        if let current {
            HStack(spacing: BWSpace.m) {
                GallerySourceBadge(source: current.kind)
                Text(GalleryFormat.dateTime(current.capturedAt)).bwFont(.small).foregroundStyle(.white)
                Text(GalleryFormat.size(current.bytes)).bwFont(.small).foregroundStyle(.white.opacity(0.7))
                Spacer()
                Text("\(index + 1) of \(images.count)").bwFont(.small).foregroundStyle(.white.opacity(0.7))
            }
            .padding(BWSpace.xxl)
            .background(.black.opacity(0.45))
        }
    }
}
