import SwiftUI

/// Invite and Visit under the counts, as on the web. Both make a link on the instance, which the app cannot do
/// yet, so they open the wall's web page, where the same buttons are.
struct WallActionsRow: View {
    let wallId: UUID

    @Environment(InstanceStore.self) private var instances
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            button("Invite", symbol: "square.and.arrow.up", hint: "Opens the wall on the web to share its invite link")
            button("Visit", symbol: "eye", hint: "Opens the wall on the web to make a one-time visitor link")
        }
    }

    private func button(_ title: String, symbol: String, hint: String) -> some View {
        Button(title, systemImage: symbol) {
            if let url = instances.pageURL(WallRoute.wall(wallId).webPath) {
                openURL(url)
            }
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        .accessibilityHint(hint)
        .disabled(instances.pageURL("/") == nil)
    }
}
