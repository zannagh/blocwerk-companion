import SwiftUI

/// The account line in onboarding and settings. Signing in itself happens on the Profile tab.
struct SignInSection: View {
    @Environment(AuthStore.self) private var auth

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if case .signedIn(let account) = auth.state {
                SettingsValueRow(title: "Signed in as", value: account?.displayName ?? "…")
            } else {
                Text("Sign in from the Profile tab after choosing your instance. Wall scans work without an account and stay on this iPhone until you share them.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }
}
