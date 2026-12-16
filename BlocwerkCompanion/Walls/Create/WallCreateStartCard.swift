import SwiftUI

/// "Start from": "Take a photo" and "Scan it" side by side, neither chosen first. Without a LiDAR scanner (and no mock
/// scan) Scan it says why it cannot be used.
struct WallCreateStartCard: View {
    @Binding var start: WallCreateStart?
    let canScan: Bool

    var body: some View {
        BWCard(title: "Start from") {
            Text("A frontal photo of the wall, or a 3D scan with the LiDAR scanner after the wall is created.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            HStack(spacing: BWSpace.l) {
                Button("Take a photo", systemImage: "camera") { start = .photo }
                Button("Scan it", systemImage: "camera.viewfinder") { start = .scan }
                    .disabled(!canScan)
            }
            .buttonStyle(BWSecondaryButtonStyle(compact: true))
            if !canScan {
                Text("Scanning needs an iPhone with a LiDAR scanner (Pro models).")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }
}
