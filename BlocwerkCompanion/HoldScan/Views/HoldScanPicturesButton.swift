import SwiftUI

/// Deletes a finished scan's pictures and keeps its model, after saying what is lost.
struct HoldScanPicturesButton: View {
    let library: HoldScanLibrary
    let item: HoldScanItem

    @State private var asks = false

    var body: some View {
        Button("Delete the pictures", role: .destructive) { asks = true }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            .confirmationDialog(
                "Delete the pictures and keep the model?", isPresented: $asks, titleVisibility: .visible
            ) {
                Button("Delete the pictures", role: .destructive) { library.deletePictures(of: item.id) }
            } message: {
                Text("This frees \(HoldSizesText.size(item.pictureBytes)). The model cannot be computed again, "
                    + "and the whole scan can no longer be shared.")
            }
    }
}
