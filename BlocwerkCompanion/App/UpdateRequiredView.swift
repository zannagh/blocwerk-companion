import SwiftUI

struct UpdateRequiredView: View {
    let close: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Update required", systemImage: "arrow.down.app")
        } description: {
            Text("This server no longer works with this version of the app. Update Blocwerk in the App Store or TestFlight. Changes waiting to be sent are kept.")
        } actions: {
            Button("Close", action: close)
                .buttonStyle(.borderedProminent)
        }
    }
}
