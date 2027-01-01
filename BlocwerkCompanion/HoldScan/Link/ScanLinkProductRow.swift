import SwiftUI

/// One product to link to: its picture, name, maker and set.
struct ScanLinkProductRow: View {
    let product: HoldsDocumentProduct
    let wallId: UUID?
    let isOn: Bool
    let pick: () -> Void

    var body: some View {
        Button(action: pick) {
            HStack(spacing: BWSpace.xl) {
                HoldProductPicture(product: product, wallId: wallId)
                VStack(alignment: .leading, spacing: BWSpace.xxs) {
                    Text(product.name).bwFont(.body).foregroundStyle(.bwTextHeading)
                    Text(detail).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                if isOn {
                    Image(systemName: "checkmark").foregroundStyle(.bwAccent).accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .padding(.horizontal, BWSpace.m)
            .background(isOn ? Color.bwAccentSoft : .clear, in: .rect(cornerRadius: BWRadius.md))
            .contentShape(.rect)
        }
        .buttonStyle(.bwRow)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var detail: String {
        let count = product.set?.count ?? 0
        return count == 0 ? product.manufacturer : "\(product.manufacturer) · set of \(count)"
    }
}
