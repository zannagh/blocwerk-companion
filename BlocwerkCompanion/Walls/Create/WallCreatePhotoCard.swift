import PhotosUI
import SwiftUI

/// "Wall Photo": one frontal photo from the library or the camera, its preview, and once there is one, whether the
/// holds are detected or placed by hand.
struct WallCreatePhotoCard: View {
    let photo: WallCreatePhoto?
    @Binding var autoDetect: Bool
    let picked: (Data) -> Void
    let taken: (UIImage) -> Void
    let remove: () -> Void

    @State private var item: PhotosPickerItem?
    @State private var showsCamera = false

    var body: some View {
        BWCard(title: "Wall Photo") {
            if let image = photo?.preview {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(.rect(cornerRadius: BWRadius.card))
                    .accessibilityLabel("Wall preview")
                WallCreateDetectChoice(autoDetect: $autoDetect)
            }
            Text("Take a frontal photo of your climbing wall with all holds visible.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            buttons
        }
        .task(id: item) {
            guard let item, let data = try? await item.loadTransferable(type: Data.self) else {
                return
            }
            self.item = nil
            picked(data)
        }
        .fullScreenCover(isPresented: $showsCamera) {
            PanelCamera { image in
                showsCamera = false
                if let image {
                    taken(image)
                }
            }
            .ignoresSafeArea()
        }
    }

    private var buttons: some View {
        HStack(spacing: BWSpace.l) {
            PhotosPicker(selection: $item, matching: .images) {
                Label(photo == nil ? "Choose a photo" : "Another photo", systemImage: "photo")
            }
            if PanelCamera.isAvailable {
                Button("Take a photo", systemImage: "camera") { showsCamera = true }
            }
            if photo != nil {
                Button("Remove", systemImage: "trash", role: .destructive, action: remove)
            }
        }
        .buttonStyle(BWSecondaryButtonStyle(compact: true))
    }
}
