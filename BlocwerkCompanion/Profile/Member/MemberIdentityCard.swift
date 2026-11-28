import SwiftUI

/// The header card of someone else's profile: avatar, name, role and member since.
struct MemberIdentityCard: View {
    let profile: UserProfile

    var body: some View {
        VStack(spacing: BWSpace.m) {
            AccountAvatar(
                account: Account(id: profile.id, displayName: profile.name, email: nil, avatarUrl: profile.avatarUrl, keyName: ""),
                size: 72)
            Text(profile.name)
                .bwFont(.pageTitle)
                .foregroundStyle(.bwTextHeading)
                .multilineTextAlignment(.center)
            BWBadge(text: profile.role, kind: .info)
            Text("Member since \(ActivityFormat.formatted(profile.memberSince, "MMMM yyyy"))")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
        .bwCard(padding: BWSpace.xxxl)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
