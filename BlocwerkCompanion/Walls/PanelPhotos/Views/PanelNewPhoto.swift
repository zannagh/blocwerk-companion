import SwiftUI

/// A new photo on this iPhone, read from its file.
struct PanelNewPhoto: View {
    let url: URL?
    var longSide = 1_200
    var fills = true

    @State private var image: UIImage?

    var body: some View {
        Color.bwBgSurfaceAlt
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().aspectRatio(contentMode: fills ? .fill : .fit)
                }
            }
            .clipped()
            .clipShape(.rect(cornerRadius: BWRadius.small))
            .accessibilityHidden(true)
            .task(id: url) {
                image = nil
                if let url {
                    image = await PanelPhotoImage.thumbnail(url, longSide: longSide)
                }
            }
    }
}
