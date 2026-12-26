import SwiftUI

/// The pill itself: what an account is for, the two ways to one, and an x. A text too tall for its room scrolls.
struct VisitorPill: View {
    let text: String
    /// Opens the sign-in, the app's only way to an account; nil where there is none.
    var signIn: (() -> Void)?
    let close: () -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        ViewThatFits(in: .vertical) {
            pill { message }
            pill { ScrollView { message } }
        }
    }

    private var message: some View {
        Text(text)
            .bwFont(.secondary)
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("visitor-pill")
    }

    private func pill(@ViewBuilder words: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.l) {
            HStack(alignment: .top, spacing: BWSpace.m) {
                words()
                    .padding(.top, BWSpace.m)
                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close")
            }
            if let signIn {
                buttons(signIn)
            }
        }
        .padding(BWSpace.xl)
        .background(.bwTopBarBg, in: .rect(cornerRadius: BWRadius.lg))
        .bwShadow(.lg)
    }

    private func buttons(_ signIn: @escaping () -> Void) -> some View {
        let isLarge = textSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(spacing: BWSpace.m)) : AnyLayout(HStackLayout(spacing: BWSpace.m))
        return layout {
            Button(action: signIn) { label("Create an account") }
                .buttonStyle(BWPrimaryButtonStyle(compact: true, fullWidth: true))
                .accessibilityIdentifier("visitor-pill-create")
            Button(action: signIn) { label("Sign in") }
                .buttonStyle(BWSecondaryButtonStyle(compact: true, fullWidth: true))
                .accessibilityIdentifier("visitor-pill-sign-in")
        }
        // As `PublicWallFooter`: the buttons stop growing where they would leave the text no room.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    /// Never cut off: a word too long for one line takes two.
    private func label(_ title: String) -> some View {
        Text(title).fixedSize(horizontal: false, vertical: true)
    }
}
