import SwiftUI

/// "This page is on the web for now", with a button that opens the same page of the instance.
struct WebPageCard: View {
    let path: String
    var message = "This page is on the web for now."

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        BWEmptyState(title: "On the web for now", message: message) {
            Button("Open in browser", systemImage: "arrow.up.right.square") {
                if let url = instances.pageURL(path) {
                    openURL(url)
                }
            }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .disabled(instances.pageURL(path) == nil)
        }
    }
}
