import SwiftUI

/// The photos that go with a scan. At least one is needed: without a photo of the wall the instance cannot process the
/// scan, so the upload waits for it. Adding and removing happens on the wall's panel photos page.
struct ScanUploadPhotos: View {
    let wallId: UUID
    let photos: ScanPhotoChoice
    let source: any WallDataSource
    /// A new wall's first scan: one wide photo of each panel is asked for.
    var perPanel = false
    let onChanged: () -> Void

    static let oneText = "Add a wide-angle photo (0.5×) of the wall first. A scan without one cannot be processed."
    static let perPanelText = "Add one wide-angle photo (0.5×) of each panel of the wall; for most home walls that is one "
        + "photo. A scan without one cannot be processed."

    @State private var showsPhotos = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if photos.count == 0 {
                BWNotice(text: perPanel ? Self.perPanelText : Self.oneText, kind: .warning)
            } else {
                Text(photos.title)
                    .bwFont(.body)
                    .foregroundStyle(.bwTextHeading)
                Text("Photos you placed on a panel take their panel along; the others get theirs on the website.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            Button(photos.count == 0 ? "Add photos" : "Change photos", systemImage: "camera") { showsPhotos = true }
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
}
