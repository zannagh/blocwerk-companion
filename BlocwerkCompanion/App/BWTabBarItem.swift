import SwiftUI

struct BWTabBarItem: View {
    let item: BarItem
    let isSelected: Bool
    let select: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AttentionBadge.self) private var attention: AttentionBadge?

    var body: some View {
        Button(action: select) {
            VStack(spacing: 3) {
                symbol
                    .overlay(alignment: .topLeading) { countMark }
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
        .accessibilityLabel(label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// What waits for the person, on Profile only; nothing while there is nothing.
    private var waiting: Int {
        item == .tab(.profile) ? attention?.count ?? 0 : 0
    }

    /// Beside the symbol, so that a long number does not cover it.
    @ViewBuilder
    private var countMark: some View {
        if waiting > 0 {
            AttentionCountMark(count: waiting)
                .offset(x: 14, y: -5)
                .accessibilityHidden(true)
        }
    }

    private var label: String {
        if item.isLive {
            return "Session, active"
        }
        return waiting > 0 ? "\(item.title), \(waiting) waiting" : item.title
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
