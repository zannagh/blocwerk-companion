import SwiftUI

/// The Wall scan tool: record a scan, or open the saved ones.
struct WallScanView: View {
    @State private var isRecording = false

    var body: some View {
        BWPage {
            BWBackTitle(title: "Wall scan")
            BWCard(title: "Record a scan") {
                Text("Walk along the wall with the LiDAR scanner. The recording is saved on this iPhone.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                if DeviceSupport.isSupported {
                    Button("Start recording", systemImage: "camera.viewfinder") {
                        isRecording = true
                    }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                } else {
                    BWNotice(
                        text: "Wall capture uses the LiDAR scanner, which Pro iPhone models have.",
                        kind: .warning)
                }
            }
            BWCard(title: "Saved scans") {
                NavigationLink {
                    PackageListView()
                        .toolbarVisibility(.hidden, for: .navigationBar)
                } label: {
                    SettingsLinkRow(title: "Saved scans")
                }
            }
        }
        .bwTopBar()
        .fullScreenCover(isPresented: $isRecording) {
            WallScanRecorder { isRecording = false }
        }
    }
}
