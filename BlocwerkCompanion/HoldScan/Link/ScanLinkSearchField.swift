import SwiftUI

/// Looks like the search's field and opens it: the search goes by manufacturer, then product.
struct ScanLinkSearchField: View {
    let open: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.md)
        Button(action: open) {
            Text("Search all products")
                .bwFont(.body)
                .foregroundStyle(.bwTextSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 11)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(.bwInputBg, in: shape)
                .overlay { shape.strokeBorder(.bwBorder, lineWidth: 1.5) }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
