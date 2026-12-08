import SwiftUI

/// A gallery tile: the 640 rendition as a square, its source badge (Snapshot, Current photo, Earlier photo) and when it
/// was taken.
struct GalleryThumb: View {
    let wallId: UUID
    let image: GalleryDocumentImage

    var body: some View {
        // The square comes first and the photo fills it as an overlay: a filled photo must not set the tile's size.
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                WallPhoto(wallId: wallId, sha: image.sha, widths: WallPhotoWidths.card) { photo in
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                }
            }
        .clipShape(.rect(cornerRadius: BWRadius.small))
        .overlay(alignment: .topLeading) {
            GallerySourceBadge(source: image.kind).padding(BWSpace.s)
        }
        .overlay(alignment: .bottomTrailing) {
            Text(GalleryFormat.date(image.capturedAt))
                .font(.system(size: 10.4, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, BWSpace.s)
                .padding(.vertical, 2)
                .background(.black.opacity(0.55), in: .capsule)
                .padding(BWSpace.s)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([image.caption, image.kind.label, GalleryFormat.date(image.capturedAt)].compactMap(\.self).joined(separator: ", "))
        .accessibilityAddTraits(.isButton)
    }
}
