import SwiftUI

/// The navy bar under the status bar: the brand, the task in the middle and the theme toggle.
struct BWTopBar: View {
    var title: String?

    var body: some View {
        ZStack {
            if let title {
                Text(title)
                    .bwFont(.navTitle)
                    .lineLimit(2)
                    .padding(.horizontal, 110)
            }
            HStack {
                Text("Blocwerk")
                    .bwFont(.brand)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                AppearanceToggleButton()
            }
            .padding(.leading, BWSpace.xl)
            .padding(.trailing, BWSpace.m)
        }
        .foregroundStyle(.white)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .frame(minHeight: 52)
        .background(.bwTopBarBg, ignoresSafeAreaEdges: .top)
    }
}

extension View {
    /// Puts the top bar above a screen.
    func bwTopBar(_ title: String? = nil) -> some View {
        safeAreaInset(edge: .top, spacing: 0) { BWTopBar(title: title) }
    }
}
