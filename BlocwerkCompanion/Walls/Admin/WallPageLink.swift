import SwiftUI

/// A row that leads to one of the wall's pages: a symbol, the title and an arrow.
struct WallPageLink: View {
    let title: String
    let symbol: String
    let route: WallRoute

    /// One width for every symbol, so that the titles stand in line.
    @ScaledMetric private var symbolWidth: CGFloat = 26

    var body: some View {
        NavigationLink(value: route) {
            HStack(spacing: BWSpace.m) {
                Image(systemName: symbol).frame(width: symbolWidth)
                Text(title).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary)
            }
            .bwFont(.button)
            .foregroundStyle(.bwTextHeading)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
