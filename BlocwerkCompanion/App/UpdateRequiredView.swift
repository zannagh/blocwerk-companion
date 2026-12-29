import SwiftUI

struct UpdateRequiredView: View {
    /// The App Store's number for this app (Xcode writes it into an uploaded archive as `adamId`).
    static let appStoreID = "6840049317"

    static let storeURL = URL(string: "itms-apps://apps.apple.com/app/id\(appStoreID)")!

    let close: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        ContentUnavailableView {
            Label("Update required", systemImage: "arrow.down.app")
        } description: {
            Text("This server no longer works with this version of the app. Update Blocwerk in the App Store or TestFlight. Changes waiting to be sent are kept.")
        } actions: {
            Button("Open App Store") { openURL(Self.storeURL) }
                .buttonStyle(.borderedProminent)
            Button("Close", action: close)
        }
    }
}
