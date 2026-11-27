import SwiftUI

/// The web app's phone tab bar: equal columns, an accent bar over the selected item.
struct BWTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                BWTabBarItem(tab: tab, isSelected: tab == selection) {
                    selection = tab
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
