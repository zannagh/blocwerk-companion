import SwiftUI

/// The switch for the mock scan in release builds; debug builds and the simulator always have it.
struct DeveloperSection: View {
    @AppStorage(MockScanAvailability.settingKey) private var mockScan = false

    var body: some View {
        BWCard(title: "Developer") {
            if MockScanAvailability.isBuiltIn {
                SettingsValueRow(title: "Mock scan", value: "Always on in this build")
            } else {
                Toggle(isOn: $mockScan) {
                    Text("Mock scan")
                        .bwFont(.body)
                        .foregroundStyle(.bwText)
                }
                .tint(.bwAccent)
            }
            Text("A synthetic wall and camera path that run the capture screen without a LiDAR iPhone and write a synthetic package.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
