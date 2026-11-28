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
            WebLinkRow(title: "Impressum", hint: "Legal notice and contact", path: "/about")
            WebLinkRow(title: "Privacy Policy", hint: "How Blocwerk handles your data", path: "/privacy")
            WebLinkRow(title: "What's new", hint: "Release notes of the instance", path: "/whats-new")
            Divider()
            NavigationLink {
                AcknowledgementsView()
            } label: {
                SettingsLinkRow(title: "Acknowledgements")
            }
        }
    }
}
