import SwiftUI

/// The holds without a product, last in the inventory. Read-only: it says where products are set.
struct HoldInventoryUnassignedRow: View {
    let unassigned: HoldInventoryUnassigned

    var body: some View {
        HStack(alignment: .top, spacing: BWSpace.m) {
            Color.clear
                .frame(width: 48, height: 48)
                .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: 6))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text(HoldInventoryText.noProduct)
                    .bwFont(.body)
                    .foregroundStyle(.bwTextHeading)
                Text(HoldInventoryText.holds(unassigned.count))
                    .bwFont(.secondary)
                    .foregroundStyle(.bwText)
                if let panels = HoldInventoryText.panels(unassigned.panels) {
                    Text(panels)
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
                Text(HoldInventoryText.whereToSet)
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(HoldInventoryText.label(unassigned))
    }
}
