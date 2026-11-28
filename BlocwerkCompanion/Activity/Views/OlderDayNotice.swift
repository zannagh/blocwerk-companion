import SwiftUI

/// "Older days are on the web for now": the device API lists activities only inside the progression window.
struct OlderDayNotice: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: BWSpace.xl) {
            Text("Older days are on the web for now.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Button("Open in browser", systemImage: "arrow.up.right.square") {
                if let url = instances.pageURL("/activity") {
                    openURL(url)
                }
            }
            .buttonStyle(BWPrimaryButtonStyle(compact: true))
            .disabled(instances.pageURL("/activity") == nil)
        }
        .frame(maxWidth: .infinity)
        .padding(BWSpace.xl)
    }
}
