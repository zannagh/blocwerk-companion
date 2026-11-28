import PhotosUI
import SwiftUI

/// Change photo and Remove photo under the avatar, as the web's pencil and bin.
struct AvatarControls: View {
    let hasPhoto: Bool
    let model: ProfileViewModel

    @State private var item: PhotosPickerItem?

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            PhotosPicker(selection: $item, matching: .images) {
                Label("Change photo", systemImage: "camera")
            }
            .bwFont(.small)
            .foregroundStyle(.bwAccent)
            if hasPhoto {
                Button("Remove photo", systemImage: "trash") { Task { await model.setAvatar(nil) } }
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
        .disabled(model.isSavingAvatar)
        .overlay { if model.isSavingAvatar { ProgressView() } }
        .onChange(of: item) { _, picked in
            guard let picked else {
                return
            }
            item = nil
            Task {
                if let data = try? await picked.loadTransferable(type: Data.self), let jpeg = AvatarImage.prepare(data) {
                    await model.setAvatar(jpeg)
                } else {
                    await model.reportAvatarFailure()
                }
            }
        }
    }
}
