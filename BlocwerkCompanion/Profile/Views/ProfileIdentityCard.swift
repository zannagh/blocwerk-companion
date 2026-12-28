import SwiftUI

/// The header card: avatar, name, role and member-since, with the display name editor under a disclosure.
struct ProfileIdentityCard: View {
    let profile: MeProfile
    let model: ProfileViewModel

    @State private var draft = ""
    @State private var isEditing = false

    var body: some View {
        VStack(spacing: BWSpace.m) {
            AccountAvatar(account: avatarAccount, size: 72, revision: model.avatarRevision)
            AvatarControls(hasPhoto: profile.avatarUrl != nil, model: model)
            FieldError(text: model.errors[.avatar])
            Text(profile.name)
                .bwFont(.pageTitle)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.center)
            if profile.showsRole {
                BWBadge(text: profile.role, kind: .info)
            }
            Text("Member since \(ActivityFormat.formatted(profile.memberSince, "MMMM yyyy"))")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            nameEditor
        }
        .frame(maxWidth: .infinity)
        .bwCard(padding: BWSpace.xxxl)
        .onAppear { draft = profile.customDisplayName ?? "" }
        .onChange(of: profile.customDisplayName) { _, name in draft = name ?? "" }
    }

    private var avatarAccount: Account {
        Account(id: profile.id, displayName: profile.name, email: nil, avatarUrl: profile.avatarUrl, keyName: "")
    }

    private var nameEditor: some View {
        DisclosureGroup("Display name", isExpanded: $isEditing) {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                BWInputField(title: profile.accountName, text: $draft)
                    .textInputAutocapitalization(.words)
                HStack(spacing: BWSpace.m) {
                    Button("Save") { Task { await model.setDisplayName(draft) } }
                        .buttonStyle(BWPrimaryButtonStyle(compact: true))
                        .disabled(model.isSavingName)
                    if profile.customDisplayName != nil {
                        Button("Reset to \(profile.accountName)") { Task { await model.setDisplayName(nil) } }
                            .buttonStyle(BWSecondaryButtonStyle(compact: true))
                            .disabled(model.isSavingName)
                    }
                }
                Text("Leave empty to use your account name (\(profile.accountName)).")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                FieldError(text: model.errors[.displayName])
            }
            .padding(.top, BWSpace.m)
        }
        .bwFont(.secondary)
        .foregroundStyle(.bwTextHeading)
        .tint(.bwTextSecondary)
    }
}
