import PhotosUI
import SwiftUI

/// The wall photo: the current one, and a new one from the photo library. A wall of several panels gets its
/// photos with a wall update instead.
struct WallPhotoCard: View {
    let wallId: UUID
    let settings: WallSettings
    let upload: (Data, String) -> Void

    @State private var picked: PhotosPickerItem?

    var body: some View {
        BWCard(title: "Photo") {
            WallPhoto(wallId: wallId, sha: settings.photoSha, widths: WallPhotoWidths.panel) { image in
                Image(uiImage: image).resizable().scaledToFit()
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .clipShape(.rect(cornerRadius: BWRadius.card))
            .accessibilityLabel("Wall photo")
            if settings.panelCount > 1 {
                Text("This wall has \(settings.panelCount) panels. Their photos are changed with a wall update.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            } else {
                PhotosPicker(selection: $picked, matching: .images) {
                    Label(settings.photoSha == nil ? "Add a photo" : "Replace the photo", systemImage: "photo")
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                Text("Location data is removed from new photos when they arrive.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
        .task(id: picked) {
            guard let picked, let data = try? await picked.loadTransferable(type: Data.self) else {
                return
            }
            let type = picked.supportedContentTypes.first?.preferredMIMEType ?? "image/jpeg"
            upload(data, type)
            self.picked = nil
        }
    }
}
