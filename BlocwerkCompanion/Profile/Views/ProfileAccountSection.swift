import SwiftUI

/// The Account tab. Email, password, two-factor, linked accounts, API keys and deleting the account stay on the web.
struct ProfileAccountSection: View {
    let profile: MeProfile
    let model: ProfileViewModel

    var body: some View {
        VStack(spacing: BWSpace.xxl) {
            AppleIDCard(profile: profile, model: model)
            AccountSecurityCard(service: model.service)
            if let answer = profile.shownOnPublicWalls {
                ShownAsCard(holding: answer, card: model.publicWalls, model: model)
                    .revealedForPublicSharing()
            }
            if let answer = profile.shownInGyms {
                ShownAsCard(holding: answer, card: model.gyms, model: model)
            }
            BWCard(title: "API keys") {
                Text("Keys for the public REST API and for wall sensors that upload readings.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                WebLinkRow(title: "API keys", hint: "Manage keys, including this device's", path: "/settings/api-keys")
            }
            BWCard(title: "Delete account") {
                Text("Erases your name, e-mail, photo, logins and training history for good. The boulders you set and the comments you wrote stay on their walls, credited to Ghost.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                WebLinkRow(title: "Delete my account", hint: "Asks you to sign in again first", path: "/settings/delete-account")
            }
        }
    }
}
