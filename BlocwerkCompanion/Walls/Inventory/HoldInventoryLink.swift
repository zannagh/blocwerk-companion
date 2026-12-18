import SwiftUI

/// "Hold inventory" on the wall page, as the web's link: the wall's holds by product.
struct HoldInventoryLink: View {
    let wallId: UUID

    var body: some View {
        NavigationLink(value: WallRoute.holdInventory(wallId)) {
            Label("Hold inventory", systemImage: "shippingbox")
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
    }
}
