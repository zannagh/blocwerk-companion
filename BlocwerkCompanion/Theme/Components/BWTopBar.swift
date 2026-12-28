import SwiftUI

/// The navy bar under the status bar: the brand, the task in the middle and the theme toggle.
struct BWTopBar: View {
    var title: String?

    @Environment(\.goToWalls) private var goToWalls

    var body: some View {
        ZStack {
            if let title {
                Text(title)
                    .bwFont(.navTitle)
                    .lineLimit(2)
                    .padding(.horizontal, 110)
            }
            HStack {
                brand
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

extension BWTopBar {
    /// "Blocwerk", a way back to My Walls like the web's brand link.
    @ViewBuilder
    fileprivate var brand: some View {
        let text = Text("Blocwerk").bwFont(.brand)
        if let goToWalls {
            Button(action: goToWalls) { text.frame(minHeight: 44) }
                .buttonStyle(.plain)
                .accessibilityLabel("Blocwerk, go to Home walls")
                .accessibilityAddTraits(.isHeader)
        } else {
            text.accessibilityAddTraits(.isHeader)
        }
    }
}

extension View {
    /// Puts the top bar above a screen.
    func bwTopBar(_ title: String? = nil) -> some View {
        safeAreaInset(edge: .top, spacing: 0) { BWTopBar(title: title) }
    }
}
