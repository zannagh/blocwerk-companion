import SwiftUI

struct BWTabBarItem: View {
    let tab: AppTab
    let isSelected: Bool
    let select: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: select) {
            VStack(spacing: 3) {
                Image(systemName: tab.symbol)
                    .environment(\.symbolVariants, .none)
                    .font(.system(size: 20))
                    .frame(height: 22)
                Text(tab.title)
                    .bwFont(.tabLabel)
            }
            .foregroundStyle(isSelected ? Color.bwAccent : .bwTextSecondary)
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
}
