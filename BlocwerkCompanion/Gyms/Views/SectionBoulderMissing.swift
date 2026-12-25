import SwiftUI

/// A gym's boulder that is not there, or not for this reader.
struct SectionBoulderMissing: View {
    let webPath: String

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        BWPageTitle("Boulder")
        BWEmptyState(message: "Boulder not found.") {
            if let url = instances.pageURL(webPath) {
                Button("Open on the web") { openURL(url) }
                    .buttonStyle(BWSecondaryButtonStyle())
                    .accessibilityHint("Opens the browser")
            }
        }
    }
}
