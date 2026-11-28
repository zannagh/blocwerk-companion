import SwiftUI

/// The gallery's lightbox: one image at a time, full screen, with close and the swipe to the next or previous one
/// (the web has arrows). Pinch or double-tap zooms.
struct GalleryLightbox: View {
    let wallId: UUID
    let images: [GalleryDocumentImage]

    @Environment(\.dismiss) private var dismiss
    @State private var index: Int

    /// Opens on the image that was tapped.
    init(wallId: UUID, images: [GalleryDocumentImage], start: Int) {
        self.wallId = wallId
        self.images = images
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
                BWBadge(text: "Snapshot", kind: .success)
                Text(GalleryFormat.date(current.capturedAt)).bwFont(.small).foregroundStyle(.white)
                Spacer()
                Text("\(index + 1) of \(images.count)").bwFont(.small).foregroundStyle(.white.opacity(0.7))
            }
            .padding(BWSpace.xxl)
            .background(.black.opacity(0.45))
        }
    }
}
