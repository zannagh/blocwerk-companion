import SwiftUI

/// The web app's phone tab bar: equal columns, an accent bar over the selected item, and a chevron strip on top that
/// folds the bar away.
struct BWTabBar: View {
    let items: [BarItem]
    let isSelected: (BarItem) -> Bool
    let select: (BarItem) -> Void
    let collapse: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button(action: collapse) {
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity, minHeight: 20)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Hide navigation bar")
            HStack(spacing: 0) {
                ForEach(items) { item in
                    BWTabBarItem(item: item, isSelected: isSelected(item)) {
                        select(item)
                    }
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .overlay(alignment: .top) {
            Rectangle().fill(.bwNavBorder).frame(height: 1)
        }
        .background {
            Color.bwNavBg
                .shadow(color: BWShadow.md.color, radius: 8, y: -2)
                .ignoresSafeArea(edges: .bottom)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }
}
