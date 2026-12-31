import SwiftUI

/// Under the product on the hold's card: its mounting, set and price, the wall's own version and the Buy link.
struct HoldEditorProductFacts: View {
    let product: HoldProduct

    var body: some View {
        HoldProductFacts(product: product.pictured, setLine: HoldProductText.set(product.set, holds: []))
        if product.changedForWall == true {
            Text(HoldProductText.ownVersion).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        if let url = HoldProductRow(product: product.pictured, count: 1).buyURL {
            Link("Buy", destination: url).bwFont(.button).accessibilityLabel("Buy \(product.name)")
        }
    }
}
