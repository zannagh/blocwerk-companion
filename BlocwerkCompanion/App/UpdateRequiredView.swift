import SwiftUI

struct UpdateRequiredView: View {
    /// The App Store's id of this app; without one the store opens its search.
    static let appStoreID: String? = nil

    static var storeURL: URL {
        let search = "itms-apps://search.itunes.apple.com/WebObjects/MZSearch.woa/wa/search?media=software&term=Blocwerk"
        return URL(string: appStoreID.map { "itms-apps://apps.apple.com/app/id\($0)" } ?? search)!
    }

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
