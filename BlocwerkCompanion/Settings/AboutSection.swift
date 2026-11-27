import SwiftUI

struct AboutSection: View {
    var body: some View {
        Section("About") {
            LabeledContent("Version", value: "\(AppInfo.version) (\(AppInfo.build))")
            LabeledContent("LiDAR capture", value: DeviceSupport.isSupported ? "Supported" : "Not supported")
        }
    }
}
