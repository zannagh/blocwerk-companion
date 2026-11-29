import SwiftUI

/// The signed-out Profile: "Sign in to <instance>". Signing in shows the link's match code first,
/// because the browser sheet covers the app; it stays on screen while the sheet is open. The
/// buttons sit in their own stack so a Sign in with Apple button can go under the first one, and "Sign in with
/// username" (a sheet with the account's username and password) under that.
struct SignInCard: View {
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var passwordSignIn: PasswordSignInModel?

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
            if let code = auth.pendingLink?.matchCode {
                MatchCodeView(code: code, message: codeMessage)
            }
            VStack(spacing: BWSpace.l) {
                buttons
            }
            Text("Wall scans work without an account and stay on this iPhone until you share them.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .bwCard()
        .sheet(item: $passwordSignIn) { model in
            PasswordSignInSheet(model: model)
        }
        .task {
            passwordSignIn = DebugLaunch.passwordSignIn
        }
    }

    private var codeMessage: String {
        auth.state == .signingIn
            ? "Check that the Blocwerk page shows this code. Only link this iPhone there if it matches."
            : "The Blocwerk page will show the same code. Only continue there if it matches."
    }

    @ViewBuilder
    private var buttons: some View {
        switch auth.state {
        case .confirming:
            Button("Continue") {
                Task { await auth.signIn() }
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            Button("Cancel") {
                auth.cancelSignIn()
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        case .signingIn:
            Button {} label: {
                ProgressView().tint(.bwOnAccent)
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .disabled(true)
            .accessibilityLabel("Signing in")
        default:
            Button("Sign in") {
                auth.prepareSignIn()
            }
            .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
            .accessibilityLabel("Sign in to \(host)")
            AppleSignInButton { Task { await auth.signInWithApple() } }
                .frame(height: 50)
                .accessibilityLabel("Sign in with Apple")
            Button("Sign in with username") {
                passwordSignIn = PasswordSignInModel()
            }
            .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        }
    }
}
