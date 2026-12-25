import SwiftUI

/// A gym, or a wall without a photo to show, as a row that opens it.
struct PlaceRow: View {
    let symbol: String
    let name: String
    var detail: String?
    var trailing = "chevron.right"

    /// Larger, the symbol would run into the text, which needs the room.
    private static let largestSymbol = DynamicTypeSize.xLarge

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            Image(systemName: symbol)
                .foregroundStyle(.bwTextSecondary)
                .dynamicTypeSize(...Self.largestSymbol)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(name)
                    .bwFont(.itemName)
                    .foregroundStyle(.bwTextHeading)
                if let detail {
                    Text(detail)
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: trailing)
                .foregroundStyle(.bwTextSecondary)
                .dynamicTypeSize(...Self.largestSymbol)
        }
        .padding(BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
