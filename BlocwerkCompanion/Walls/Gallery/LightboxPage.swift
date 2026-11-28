import SwiftUI

/// One image of the lightbox: the sharpest rendition the instance holds, zoomable.
struct LightboxPage: View {
    let wallId: UUID
    let image: GalleryDocumentImage

    @State private var zoom: CGFloat = 1

    var body: some View {
        WallPhoto(wallId: wallId, sha: image.sha, widths: WallPhotoWidths.zoomed + WallPhotoWidths.card) { photo in
            ZoomableArea(aspect: photo.size.width / max(photo.size.height, 1), zoom: $zoom) { size in
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size.width, height: size.height)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityLabel(image.title)
    }
}
