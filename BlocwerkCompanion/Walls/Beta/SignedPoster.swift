import SwiftUI

/// A poster the instance serves only with the key, kept while the tile is on screen; a quiet tile without one.
struct SignedPoster: View {
    let video: BetaVideo
    var service: (any BetaVideoService)?

    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Rectangle().fill(.bwBgSurfaceAlt)
            }
        }
        .task(id: video.id) {
            guard video.thumbnailUrl != nil else {
                return
            }
            image = await service?.poster(of: video).flatMap(UIImage.init(data:))
        }
    }
}
