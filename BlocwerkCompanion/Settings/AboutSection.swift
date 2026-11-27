import SwiftUI

struct AboutSection: View {
    var body: some View {
        BWCard(title: "About") {
            SettingsValueRow(title: "Version", value: "\(AppInfo.version) (\(AppInfo.build))")
            HStack {
                Text("LiDAR capture")
                    .bwFont(.body)
                    .foregroundStyle(.bwText)
                Spacer()
                BWChip(
                    text: DeviceSupport.isSupported ? "Supported" : "Not supported",
                    kind: DeviceSupport.isSupported ? .success : .warning)
            }
            .accessibilityElement(children: .combine)
            Divider()
            NavigationLink {
                AcknowledgementsView()
            } label: {
                SettingsLinkRow(title: "Acknowledgements")
            }
        }
    }
}
