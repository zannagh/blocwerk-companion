import SwiftUI

struct CameraDeniedView: View {
    var message = "Allow camera access in Settings to capture a wall."

    @Environment(\.openURL) private var openURL

    var body: some View {
        BWPage {
            BWPageTitle("Capture")
            BWEmptyState(
                title: "Camera access is off",
                message: message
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
