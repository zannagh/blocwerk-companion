import SwiftUI

/// "Apple ID": whether Sign in with Apple is linked to this account, with Link Apple ID and Unlink. Linking asks Apple;
/// unlinking asks first and leaves the other ways to sign in as they are.
struct AppleIDCard: View {
    let profile: MeProfile
    let model: ProfileViewModel

    @Environment(AuthStore.self) private var auth
    @State private var confirmsUnlink = false

    var body: some View {
        let linked = profile.appleLinked == true
        BWCard(title: "Apple ID") {
            Text(linked
                ? "Your Apple ID is linked: Sign in with Apple signs this device in to your account."
                : "Link your Apple ID to sign in with Apple, for example after Face ID or Touch ID changed.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            if linked {
                Button("Unlink") { confirmsUnlink = true }
                    .buttonStyle(BWDangerButtonStyle(compact: true))
                    .disabled(model.isChangingApple)
                // Replacing one Apple ID by another is not done here: the instance links only an account without one.
                WebLinkRow(title: "Replace on the web", hint: "Link a different Apple ID", path: "/profile?tab=account")
            } else {
                Button("Link Apple ID") { Task { await model.linkApple(using: auth.appleAuthorizer) } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                    .disabled(model.isChangingApple)
            }
            FieldError(text: model.errors[.apple])
        }
        .confirmationDialog("Unlink your Apple ID?", isPresented: $confirmsUnlink, titleVisibility: .visible) {
            Button("Unlink", role: .destructive) { Task { await model.unlinkApple() } }
        } message: {
            Text("You can still sign in the other ways, and link it again later.")
        }
    }
}
