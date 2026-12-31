import SwiftUI

/// One product of the inventory: picture, manufacturer · name, how many holds, where, and a Buy link when there is one.
struct HoldInventoryRow: View {
    let group: HoldInventoryGroup
    let wallId: UUID

    @Environment(\.dynamicTypeSize) private var typeSize

    /// At the large text sizes the words get the whole width, under the picture.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m))
            : AnyLayout(HStackLayout(alignment: .top, spacing: BWSpace.m))
    }

    var body: some View {
        layout {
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
            if let url = group.buyURL {
                Link("Buy", destination: url)
                    .bwFont(.button)
                    .accessibilityLabel("Buy \(group.product.name)")
            }
        }
    }
}
