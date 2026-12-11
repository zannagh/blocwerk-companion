import SwiftUI

/// The account line in App settings. Signing in itself happens on the Profile tab.
struct SignInSection: View {
    @Environment(AuthStore.self) private var auth

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if case .signedIn(let account) = auth.state {
                SettingsValueRow(title: "Signed in as", value: account?.displayName ?? "…")
            } else {
                Text("Sign in on the Profile tab. Wall scans work without an account and stay on this device until you share them.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }
}
