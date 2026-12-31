import SwiftUI

/// Under a product's name: how it mounts, its set and its price. Nothing from an instance that does not say.
struct HoldProductFacts: View {
    let product: HoldsDocumentProduct
    /// The set's line, as the place words it.
    let setLine: String?

    @Environment(\.locale) private var locale
    @State private var showsAll = false

    var body: some View {
        let prices = HoldProductText.prices(product.prices, region: .of(locale))
        VStack(alignment: .leading, spacing: BWSpace.xxs) {
            if let mounts = HoldProductText.mounts(product.mounts) {
                line(mounts).accessibilityLabel("Mounted with: \(mounts)")
            }
            if let setLine {
                line(setLine)
            }
            if let picked = prices.picked {
                line(words(picked))
            }
            if showsAll {
                ForEach(prices.others, id: \.region) { line(words($0)) }
            }
            if !prices.others.isEmpty {
                Button(showsAll ? "Fewer prices" : "Prices for other regions") {
                    showsAll.toggle()
                }
                .buttonStyle(.plain)
                .bwFont(.secondary)
                .foregroundStyle(.bwAccent)
                .frame(minHeight: 44)
                .contentShape(.rect)
                .accessibilityLabel(showsAll ? "Fewer prices of \(product.name)" : "Prices for other regions of \(product.name)")
            }
        }
    }

    private func words(_ price: HoldProductPrice) -> String {
        HoldProductText.price(price, isSet: product.set?.isEmpty == false)
    }

    private func line(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
