import SwiftUI

/// The signed-out Profile: "Sign in to <instance>". The buttons sit in their own stack so a Sign
/// in with Apple button can go under the first one.
struct SignInCard: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth

    private var host: String {
        instances.active?.host() ?? "Blocwerk"
    }

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            BWBrandMark(size: 64)
            VStack(spacing: BWSpace.m) {
                Text("Sign in to \(host)")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Text("Link this iPhone to your Blocwerk account. You sign in on the web page that opens, then confirm the link.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            .multilineTextAlignment(.center)
            if let notice = auth.notice {
                BWNotice(text: notice, kind: .warning)
            }
            VStack(spacing: BWSpace.l) {
                signInButton
            }
            Text("Wall scans work without an account and stay on this iPhone until you share them.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .bwCard()
    }

    private var signInButton: some View {
        Button {
            Task { await auth.signIn() }
        } label: {
            if auth.state == .signingIn {
                ProgressView().tint(.bwOnAccent)
            } else {
                Text("Sign in")
            }
        }
        .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
        .disabled(auth.state == .signingIn)
        .accessibilityLabel("Sign in to \(host)")
    }
}
