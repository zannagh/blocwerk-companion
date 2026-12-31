import SwiftUI

/// Stands in for the recording of a wall while a hold is computed: both need the memory and the graphics of the iPhone.
/// It goes by itself when the computation is over.
struct HoldComputingNotice: View {
    let library: HoldScanLibrary
    let close: () -> Void

    @State private var isStopping = false

    var body: some View {
        BWPage {
            BWCard(title: "A hold is being computed") {
                Text("A wall scan and the 3D model of a hold cannot run at the same time. Wait for the model, or stop it. "
                    + "The pictures of the hold are kept.")
                    .bwFont(.body)
                    .foregroundStyle(.bwText)
                if isStopping {
                    ProgressView("Stopping")
                } else {
                    Button("Stop computing") {
                        isStopping = true
                        library.stop()
                    }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                }
                Button("Close", action: close)
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
        }
    }
}
