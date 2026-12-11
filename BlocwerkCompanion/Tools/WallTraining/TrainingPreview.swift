import SwiftUI

/// A project's preview picture, read with the device key (people already grey).
struct TrainingPreview: View {
    let id: UUID
    let service: any WallTrainingService

    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                Rectangle().fill(Color.bwBgSurface)
                    .overlay { Image(systemName: "photo").foregroundStyle(.bwTextSecondary) }
            }
        }
        .accessibilityHidden(true)
        .task(id: id) {
            image = (try? await service.preview(id)).flatMap(UIImage.init(data:))
        }
    }
}
