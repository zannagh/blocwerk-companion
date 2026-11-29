import SwiftUI

struct BWTabBarItem: View {
    let item: BarItem
    let isSelected: Bool
    let select: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: select) {
            VStack(spacing: 3) {
                symbol
                    .frame(height: 22)
                Text(item.title)
                    .bwFont(.tabLabel)
            }
            .foregroundStyle(isSelected || item.isLive ? Color.bwAccent : .bwTextSecondary)
            .frame(maxWidth: .infinity, minHeight: 58)
            .overlay(alignment: .top) {
                Capsule()
                    .fill(.bwAccent)
                    .frame(width: 28, height: 2)
                    .opacity(isSelected ? 1 : 0)
                    .scaleEffect(x: isSelected ? 1 : 0.2)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The live session's item is a filled red dot, as on the web; the others are outlined symbols.
    @ViewBuilder
    private var symbol: some View {
        if item.isLive {
            Image(systemName: item.symbol).font(.system(size: 14))
        } else {
            Image(systemName: item.symbol)
                .environment(\.symbolVariants, .none)
                .font(.system(size: 20))
        }
    }
}
