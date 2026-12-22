import SwiftUI

/// The small picture beside what somebody wrote or did, as the web's `UserAvatar`: theirs where they have one, else
/// their initial in a circle, and an empty circle for a member the reader may not see.
struct AuthorAvatar: View {
    let id: UUID?
    let name: String
    /// Nil without a picture.
    let avatarUrl: String?
    /// Changes when the picture does while its address stays the same.
    var revision = 0
    var size: CGFloat = 28

    var body: some View {
        if let id, let avatarUrl {
            AccountAvatar(
                account: Account(id: id, displayName: name, email: nil, avatarUrl: avatarUrl, keyName: ""),
                size: size, revision: revision)
        } else {
            Text(Self.initial(of: name, isKnown: id != nil))
                .bwFont(.chip)
                .foregroundStyle(.bwOnSecondaryTint)
                .frame(width: size, height: size)
                .background(.bwSecondaryTint, in: .circle)
                .accessibilityHidden(true)
        }
    }

    /// The name's initial; none for a member the reader may not see or an empty name.
    static func initial(of name: String, isKnown: Bool) -> String {
        let name = name.trimmingCharacters(in: .whitespaces)
        if name.isEmpty || (!isKnown && name == "A member") {
            return ""
        }
        return String(name.prefix(1))
    }
}
