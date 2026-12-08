import AVFoundation
import PhotosUI
import SwiftUI

/// Where new photos come from: the camera, or several from the photo library.
struct PanelAddCard: View {
    let model: PanelPhotosModel
    let ask: () -> Void
    @Binding var showsCamera: Bool

    @Environment(\.openURL) private var openURL
    @State private var picked: [PhotosPickerItem] = []
    @State private var isCameraDenied = false
    @State private var isReading = false

    var body: some View {
        BWCard(title: "Add photos") {
            Text("Photograph one panel after the other, straight on; use the wide angle (0.5×) when a panel does not fit. "
                + "After each photo you say which panel it is.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            Text("Skip a side you only see at a steep angle: holds are hard to find there, and a panel without a new "
                + "photo keeps its old one.")
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            if PanelCamera.isAvailable {
                Button("Take a photo", systemImage: "camera") { Task { await openCamera() } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            }
            PhotosPicker(selection: $picked, matching: .images) {
                Label("Choose from your photos", systemImage: "photo.on.rectangle")
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            if isReading {
                BWLoadingText()
            }
            if isCameraDenied {
                BWNotice(text: "Camera access is off. Allow it in Settings to take photos.")
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .disabled(isReading)
        .task(id: picked) { await addPicked() }
    }

    private func openCamera() async {
        isCameraDenied = !(await AVCaptureDevice.requestAccess(for: .video))
        showsCamera = !isCameraDenied
    }

    private func addPicked() async {
        guard !picked.isEmpty else {
            return
        }
        isReading = true
        for item in picked {
            if let data = try? await item.loadTransferable(type: Data.self) {
                await model.add(data)
            } else if !Task.isCancelled {
                model.failure = "A photo could not be read from your library."
            }
        }
        isReading = false
        guard !Task.isCancelled else {
            return
        }
        picked = []
        ask()
    }
}
