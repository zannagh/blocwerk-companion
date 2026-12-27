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
            .foregroundStyle(tint)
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
        .accessibilityLabel(item.isLive ? "Session, active" : item.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var tint: Color {
        item.isLive ? .bwLabelSend : isSelected || item.isLogging ? .bwAccent : .bwTextSecondary
    }

    /// The live session's item is a green dot that breathes, still with reduced motion; the one for a past session being
    /// logged is red; the others are outlined symbols.
    @ViewBuilder
    private var symbol: some View {
        if item.isDot {
            Image(systemName: item.symbol).font(.system(size: 16))
                .symbolEffect(.breathe, options: .repeat(.continuous), isActive: !reduceMotion)
        } else {
            Image(systemName: item.symbol)
                .environment(\.symbolVariants, .none)
                .font(.system(size: 20))
        }
    }
}
