import SwiftUI

/// The signed-in Profile: who this iPhone is linked as, and Sign out.
struct AccountCard: View {
    let account: Account?

    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var isSigningOut = false
    @State private var leaving: URL?

    var body: some View {
        BWCard(title: "Account") {
            HStack(spacing: BWSpace.xl) {
                AccountAvatar(account: account)
                VStack(alignment: .leading, spacing: BWSpace.xxs) {
                    Text(account?.displayName ?? "Signed in")
                        .bwFont(.itemName)
                        .foregroundStyle(.bwTextHeading)
                    Text(account?.email ?? instances.active?.host() ?? "")
                        .bwFont(.secondary)
                        .foregroundStyle(.bwTextSecondary)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            SettingsValueRow(title: "Instance", value: instances.active?.host() ?? "")
            SettingsValueRow(title: "Key", value: account?.keyName ?? "Stored on this iPhone")
            Text("You can also revoke this iPhone's key under API keys on the web.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Button("Sign out") { leaving = instances.active }
                .buttonStyle(BWDangerButtonStyle(fullWidth: true))
                .disabled(isSigningOut)
        }
        .confirmsUnsentWrites(signingOutOf: $leaving) { _ in signOut() }
    }

    private func signOut() {
        isSigningOut = true
        Task {
            await auth.signOut()
            isSigningOut = false
        }
    }
}
