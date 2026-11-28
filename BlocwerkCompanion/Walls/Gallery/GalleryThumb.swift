import SwiftUI

/// A gallery tile: the 640 rendition as a square, the Snapshot badge and when it was taken.
struct GalleryThumb: View {
    let wallId: UUID
    let image: GalleryDocumentImage

    var body: some View {
        WallPhoto(wallId: wallId, sha: image.sha, widths: WallPhotoWidths.card) { photo in
            Image(uiImage: photo)
                .resizable()
                .scaledToFill()
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(.rect(cornerRadius: BWRadius.small))
        .overlay(alignment: .topLeading) {
            BWBadge(text: "Snapshot", kind: .success).padding(BWSpace.s)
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
        .accessibilityLabel("\(image.title), \(GalleryFormat.date(image.capturedAt))")
        .accessibilityAddTraits(.isButton)
    }
}
