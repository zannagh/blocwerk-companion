import SwiftUI

/// The hold products the boulder's holds are, as the web page's "Holds" list: picture, manufacturer · name, how many
/// of the boulder's holds, and a Buy link when there is one. Nothing without a product (or from an older instance).
struct BoulderHoldProductsCard: View {
    let rows: [HoldProductRow]
    let wallId: UUID

    @Environment(\.dynamicTypeSize) private var typeSize

    /// At the large text sizes the words get the whole width, under the picture.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m))
            : AnyLayout(HStackLayout(alignment: .top, spacing: BWSpace.m))
    }

    var body: some View {
        if !rows.isEmpty {
            BWCard(title: "Holds") {
                ForEach(rows) { row in
                    line(row)
                }
            }
        }
    }

    private func line(_ row: HoldProductRow) -> some View {
        layout {
            HoldProductPicture(product: row.product, wallId: wallId)
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                HStack(spacing: BWSpace.s) {
                    Text("\(row.product.manufacturer) · \(row.product.name)")
                        .bwFont(.body)
                        .foregroundStyle(.bwTextHeading)
                    if row.count > 1 {
                        Text("×\(row.count)").bwFont(.small).foregroundStyle(.bwTextSecondary)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Self.label(row))
                HoldProductFacts(product: row.product, setLine: HoldProductText.set(row.product.set, holds: row.setHolds))
                HoldProductOwnVersionLine(productId: row.id, wallId: wallId)
                ProductModelButtons(shapes: ProductModelRef.all(of: row.product, wallId: wallId))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let url = row.buyURL {
                Link("Buy", destination: url)
                    .bwFont(.button)
                    .accessibilityLabel("Buy \(row.product.name)")
            }
        }
    }

    nonisolated static func label(_ row: HoldProductRow) -> String {
        let name = "\(row.product.manufacturer) \(row.product.name)"
        return row.count > 1 ? "\(name), \(row.count) holds" : name
    }
}
