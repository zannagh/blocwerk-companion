import SwiftUI

/// One product of the inventory: picture, manufacturer · name, how many holds, where, and a Buy link when there is one.
struct HoldInventoryRow: View {
    let group: HoldInventoryGroup
    let wallId: UUID

    var body: some View {
        HStack(alignment: .top, spacing: BWSpace.m) {
            HoldProductPicture(product: group.product, wallId: wallId)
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
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(HoldProductFactsBelow(group: group, wallId: wallId))
            Spacer(minLength: 0)
            if let url = group.buyURL {
                Link("Buy", destination: url)
                    .bwFont(.button)
                    .accessibilityLabel("Buy \(group.product.name)")
            }
        }
    }
}
