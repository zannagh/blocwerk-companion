import SwiftUI

/// The photos that go with a scan. At least one is needed: without a photo of the wall the instance cannot process the
/// scan, so the upload waits for it. Adding and removing happens on the wall's panel photos page.
struct ScanUploadPhotos: View {
    let wallId: UUID
    let count: Int
    let source: any WallDataSource
    let onChanged: () -> Void

    @State private var showsPhotos = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if count == 0 {
                BWNotice(
                    text: "Add a wide-angle photo (0.5×) of the wall first. A scan without one cannot be processed.",
                    kind: .warning)
            } else {
                Text(Self.title(count))
                    .bwFont(.body)
                    .foregroundStyle(.bwTextHeading)
                Text("Photos you placed on a panel take their panel along; the others get theirs on the website.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            Button(count == 0 ? "Add photos" : "Change photos", systemImage: "camera") { showsPhotos = true }
                .buttonStyle(.bwSecondary)
        }
        .sheet(isPresented: $showsPhotos, onDismiss: onChanged) {
            NavigationStack {
                PanelPhotosPage(wallId: wallId)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showsPhotos = false }
                        }
                    }
            }
            .environment(\.wallDataSource, source)
        }
    }

    static func title(_ count: Int) -> String {
        count == 1 ? "1 photo of this wall goes with the scan"
            : "\(min(count, ScanPhotoAdder.maxPhotos)) photos of this wall go with the scan"
    }
}
