import SwiftUI

/// A member as an admin sees them: picture and name (to their profile), the role to change, and a button to
/// remove them. The owner keeps "Owner"; the admin cannot change or remove themselves.
struct WallMemberAdminRow: View {
    let member: WallMember
    let wallId: UUID
    let isReader: Bool
    let setRole: (WallRole) -> Void
    let remove: () -> Void

    var body: some View {
        HStack(spacing: BWSpace.m) {
            NavigationLink(value: WallRoute.member(member.userId, wallId: wallId)) {
                HStack(spacing: BWSpace.xl) {
                    AccountAvatar(
                        account: Account(id: member.userId, displayName: member.name, email: nil, avatarUrl: member.avatarUrl, keyName: ""),
                        size: 36)
                    Text(member.name).bwFont(.body).foregroundStyle(.bwText).lineLimit(1)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens their profile")
            Spacer(minLength: 0)
            if member.isHiddenAccount {
                BWBadge(text: "Hidden", kind: .info)
                    .accessibilityLabel("Hidden account: only wall admins see it here")
            }
            if member.isOwner || isReader {
                BWBadge(text: member.badge, kind: member.isOwner ? .accent : .success)
            } else {
                Picker("Role of \(member.name)", selection: Binding(get: { WallRole(rawValue: member.role) ?? .member }, set: setRole)) {
                    ForEach(WallRole.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.menu)
                .fixedSize()
                Button("Remove \(member.name)", systemImage: "person.badge.minus", action: remove)
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.bwDangerText)
                    .frame(width: 40, height: 44)
            }
        }
        .padding(.vertical, BWSpace.xs)
        .padding(.horizontal, BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
        .bwShadow(.sm)
    }
}
