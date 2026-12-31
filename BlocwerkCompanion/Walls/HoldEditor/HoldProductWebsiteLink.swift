import SwiftUI

/// The product itself is changed on the website only, on the wall's inventory.
struct HoldProductWebsiteLink: View {
    let wallId: UUID?

    @Environment(InstanceStore.self) private var instances

    var body: some View {
        if let wallId, let url = instances.pageURL(WallRoute.holdInventory(wallId).webPath) {
            Link(destination: url) {
                Text("Change it on the website").multilineTextAlignment(.leading)
            }
            .bwFont(.secondary)
            .frame(minHeight: 44)
            .accessibilityHint("Opens the browser")
        }
    }
}
