import SwiftUI

struct CameraDeniedView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        BWPage {
            BWPageTitle("Capture")
            BWEmptyState(
                title: "Camera access is off",
                message: "Allow camera access in Settings to capture a wall."
            ) {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
                .buttonStyle(.bwPrimary)
            }
        }
        .bwTopBar()
    }
}
