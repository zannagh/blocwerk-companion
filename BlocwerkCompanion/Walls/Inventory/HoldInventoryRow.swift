import SwiftUI

/// One product of the inventory: picture, manufacturer · name, how many holds, where, and a Buy link when there is one.
struct HoldInventoryRow: View {
    let group: HoldInventoryGroup

    var body: some View {
        HStack(alignment: .top, spacing: BWSpace.m) {
            HoldProductPicture(product: group.product)
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text("\(group.product.manufacturer) · \(group.product.name)")
                    .bwFont(.body)
                    .foregroundStyle(.bwTextHeading)
                Text(HoldInventoryText.holds(group.count))
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                if let panels = HoldInventoryText.panels(group.panels) {
                    Text(panels)
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(HoldInventoryText.label(group))
            Spacer(minLength: 0)
            if let url = group.buyURL {
                Link("Buy", destination: url)
                    .bwFont(.button)
                    .accessibilityLabel("Buy \(group.product.name)")
            }
        }
    }
}
