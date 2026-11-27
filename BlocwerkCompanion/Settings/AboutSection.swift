import SwiftUI

struct AboutSection: View {
    var body: some View {
        Section("About") {
            LabeledContent("Version", value: "\(AppInfo.version) (\(AppInfo.build))")
        }
    }
}
