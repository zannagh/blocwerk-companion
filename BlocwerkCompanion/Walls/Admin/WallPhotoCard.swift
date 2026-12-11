import PhotosUI
import SwiftUI

/// The wall photo: the current one, and on a wall with no photo and no panels, one from the photo library (sent as
/// JPEG, which also drops the photo's metadata), with its holds detected or left to be placed by hand, as at creation.
/// Any other wall changes its photos with a wall update.
struct WallPhotoCard: View {
    let wallId: UUID
    let settings: WallSettings
    let upload: (Data, String, Bool) -> Void

    @State private var picked: PhotosPickerItem?
    @State private var autoDetect = true

    var body: some View {
        BWCard(title: "Photo") {
            WallPhoto(wallId: wallId, sha: settings.photoSha, widths: WallPhotoWidths.panel) { image in
                Image(uiImage: image).resizable().scaledToFit()
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .clipShape(.rect(cornerRadius: BWRadius.card))
            .accessibilityLabel("Wall photo")
            if !settings.canAddPhoto {
                Text(note)
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            } else {
                WallCreateDetectChoice(autoDetect: $autoDetect)
                PhotosPicker(selection: $picked, matching: .images) {
                    Label("Add a photo", systemImage: "photo")
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                Text("Location data is removed from new photos when they arrive.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
        .task(id: picked) {
            guard let picked, let data = try? await picked.loadTransferable(type: Data.self),
                  let jpeg = UIImage(data: data)?.jpegData(compressionQuality: 0.85)
            else {
                return
            }
            upload(jpeg, "image/jpeg", autoDetect)
            self.picked = nil
        }
    }

    private var note: String {
        settings.panelCount > 1
            ? "This wall has \(settings.panelCount) panels. Their photos are changed with a wall update."
            : "The wall's photo is changed with a wall update."
    }
}
