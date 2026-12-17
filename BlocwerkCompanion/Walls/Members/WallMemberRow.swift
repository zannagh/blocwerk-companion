import SwiftUI

/// A member: picture, name (a link to their profile), the Owner or role badge, and "Blocked" for someone the reader
/// blocked.
struct WallMemberRow: View {
    let member: WallMember
    let wallId: UUID

    @Environment(ModerationStore.self) private var moderation

    var body: some View {
        NavigationLink(value: WallRoute.member(member.userId, wallId: wallId)) {
            HStack(spacing: BWSpace.xl) {
                AccountAvatar(
                    account: Account(id: member.userId, displayName: member.name, email: nil, avatarUrl: member.avatarUrl, keyName: ""),
                    size: 36)
                Text(member.name)
                    .bwFont(.body)
                    .foregroundStyle(.bwText)
                Spacer(minLength: 0)
                if moderation.isBlocked(member.userId) {
                    BWBadge(text: "Blocked", kind: .warning)
                }
                BWBadge(text: member.badge, kind: member.isOwner ? .accent : (member.role == "Member" ? .info : .success))
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.bwTextSecondary)
            }
            .padding(.vertical, BWSpace.m)
            .padding(.horizontal, BWSpace.xl)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
            .bwShadow(.sm)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens their profile")
    }
}
