import SwiftUI

/// "Security": email, password sign-in, two-factor and linked logins as the instance reports them, read-only. Every
/// change stays on the web, behind a full sign-in; the button opens that page of the instance in the browser.
struct AccountSecurityCard: View {
    let service: any ProfileService

    @State private var model: AccountSecurityModel?

    var body: some View {
        BWCard(title: "Security") {
            switch model?.phase ?? .loading {
            case .loading:
                BWLoadingText()
            case .loaded(let security):
                rows(security)
                webLink(security.manageUrl)
            case .unavailable:
                Text("Your e-mail, password, two-factor authentication and linked accounts are managed on the web.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                webLink("/profile?tab=account")
            case .failed(let message):
                Text(message).bwFont(.small).foregroundStyle(.bwTextSecondary)
                Button("Try again") { Task { await model?.load() } }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
            }
        }
        .task(id: service.cacheIdentity) {
            let model = AccountSecurityModel(service: service)
            self.model = model
            await model.load()
        }
    }

    @ViewBuilder
    private func rows(_ security: AccountSecurity) -> some View {
        SecurityValueRow(label: "E-mail", value: Self.emailText(security))
        if let username = security.loginUsername {
            SecurityValueRow(label: "Username", value: username)
        }
        SecurityValueRow(label: "Password", value: security.hasPassword ? "Set" : "Not set")
        SecurityValueRow(label: "Two-factor", value: security.totpEnabled ? "On" : "Off")
        if let left = security.codesLeft {
            SecurityValueRow(label: "Recovery codes", value: "\(left) left")
        }
        if let warning = security.codesWarning {
            BWNotice(text: warning)
        }
        SecurityValueRow(
            label: "Linked logins",
            value: security.linkedProviders.isEmpty ? "None" : security.linkedProviders.map(Self.providerName).joined(separator: ", "))
        Text("Changes are made on the web, where you sign in in full.")
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
    }

    private func webLink(_ path: String) -> some View {
        WebLinkRow(title: "Manage on the web", hint: "Opens in the browser", path: path)
    }

    /// The instance names providers in lower case (`github`, `google`, `microsoft`, `apple`).
    static func providerName(_ id: String) -> String {
        switch id.lowercased() {
        case "github": "GitHub"
        case "google": "Google"
        case "microsoft": "Microsoft"
        case "apple": "Apple"
        default: id.capitalized
        }
    }

    static func emailText(_ security: AccountSecurity) -> String {
        guard let email = security.email, !email.isEmpty else {
            return "None"
        }
        return security.emailVerified ? email : "\(email) (not verified)"
    }
}
