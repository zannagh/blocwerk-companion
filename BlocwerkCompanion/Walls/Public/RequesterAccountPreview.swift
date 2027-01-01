import SwiftUI

/// Said before anything is sent: who sees what of the reader, with the two values as the admins will see them.
struct RequesterAccountPreview: View {
    let account: RequesterAccount

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Ask the wall's admins to let you in.")
                .bwFont(.body)
                .foregroundStyle(.bwText)
            Text(Self.sentence(hasEmail: account.email != nil))
                .bwFont(.body)
                .foregroundStyle(.bwText)
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(account.name).bwFont(.button).foregroundStyle(.bwTextHeading)
                if let email = account.email {
                    Text(email)
                        .bwFont(.secondary)
                        .foregroundStyle(.bwTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if account.showsNotConfirmed {
                    BWBadge(text: "not confirmed", kind: .warning)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(BWSpace.l)
            .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.md))
            .accessibilityElement(children: .combine)
        }
    }

    static func sentence(hasEmail: Bool) -> String {
        hasEmail
            ? "The wall's admins will see your name and e-mail address."
            : "The wall's admins will see your name, and your e-mail address if you add one."
    }
}
