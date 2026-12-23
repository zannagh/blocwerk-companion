import SwiftUI

/// "Suggest a gym": the form is on the web.
struct SuggestGymButton: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let url = instances.pageURL("/gyms/suggest") {
            Button("Suggest a gym") { openURL(url) }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .accessibilityHint("Opens the browser")
        }
    }
}
