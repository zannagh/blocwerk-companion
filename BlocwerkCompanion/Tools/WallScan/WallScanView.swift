import SwiftUI

/// The Wall scan tool: record a scan, or open the saved ones.
struct WallScanView: View {
    @State private var isRecording = false
    @State private var opensSaved = DebugLaunch.scanSample != nil
    @AppStorage(MockScanAvailability.settingKey) private var mockSetting = false

    var body: some View {
        BWPage {
            BWBackTitle(title: "Wall scan")
            BWCard(title: "Record a scan") {
                Text("Walk along the wall with the LiDAR scanner. The recording is saved on this device.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                if DeviceSupport.isSupported {
                    Button("Start recording", systemImage: "camera.viewfinder") {
                        isRecording = true
                    }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                } else if MockScanAvailability.isEnabled(setting: mockSetting) {
                    Button("Start mock scan", systemImage: "cube.transparent") {
                        isRecording = true
                    }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                } else {
                    BWNotice(
                        text: "Wall capture uses the LiDAR scanner, which Pro iPhone and iPad models have.",
                        kind: .warning)
                }
            }
            BWCard(title: "Saved scans") {
                NavigationLink {
                    PackageListView()
                        .toolbarVisibility(.hidden, for: .navigationBar)
                        .systemSwipeBack()
                } label: {
                    SettingsLinkRow(title: "Saved scans")
                }
            }
        }
        .bwTopBar()
        .onAppear {
            if MockScanOptions.from().opensRecorder {
                isRecording = true
            }
        }
        .navigationDestination(isPresented: $opensSaved) {
            PackageListView()
                .toolbarVisibility(.hidden, for: .navigationBar)
                .systemSwipeBack()
        }
        .fullScreenCover(isPresented: $isRecording) {
            WallScanRecorder { isRecording = false }
        }
    }
}
