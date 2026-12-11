import SwiftUI

/// The hint over a read-only wall that an account does more, in the style of the wall's other banners
/// (`WallUpdateBanner`), with the way to sign in.
struct SignInBanner: View {
    static let title = "Sign in to use Blocwerk with all features"
    static let hint =
        "This wall can only be looked at. With an account you log ticks, rate and comment, and see your own walls."

    @Environment(\.openSignIn) private var openSignIn

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text(Self.title).bwFont(.button).foregroundStyle(.bwTextHeading)
            Text(Self.hint).bwFont(.small).foregroundStyle(.bwTextSecondary)
            if let openSignIn {
                Button("Sign in") { openSignIn() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(BWSpace.l)
        .background(.bwInfoBg, in: .rect(cornerRadius: BWRadius.card))
    }
}
