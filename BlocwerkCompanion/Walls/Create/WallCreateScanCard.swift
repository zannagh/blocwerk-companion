import SwiftUI

/// "Scan it" chosen: what happens after Create Wall, and the way back to a photo.
struct WallCreateScanCard: View {
    let usePhoto: () -> Void

    var body: some View {
        BWCard(title: "3D scan") {
            Text("Once the wall is created, scan it with the LiDAR scanner, then add one wide photo (0.5×) of each "
                + "panel. For most home walls that is one photo. The scan is uploaded and processed into the wall's 3D model.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Button("Take a photo instead", systemImage: "camera", action: usePhoto)
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        }
    }
}
