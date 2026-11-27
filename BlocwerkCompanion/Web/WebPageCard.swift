import SwiftUI

/// "This page is on the web for now", with a button that opens the same page of the instance.
struct WebPageCard: View {
    let path: String
    var message = "This page is on the web for now."

    @Environment(AppSettings.self) private var settings
    @Environment(\.openURL) private var openURL

    var body: some View {
        BWEmptyState(title: "On the web for now", message: message) {
            Button("Open in browser", systemImage: "arrow.up.right.square") {
                if let url = settings.pageURL(path) {
                    openURL(url)
                }
            }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .disabled(settings.pageURL(path) == nil)
        }
    }
}
