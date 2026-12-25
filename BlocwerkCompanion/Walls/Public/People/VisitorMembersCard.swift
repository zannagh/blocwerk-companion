import SwiftUI

/// The members who share their info, by name alone: no link, picture, role or count. The line under them is the same on
/// every wall.
struct VisitorMembersCard: View {
    let members: [String]

    var body: some View {
        BWCard {
            ForEach(Array(members.enumerated()), id: \.offset) { _, name in
                HStack(spacing: BWSpace.m) {
                    // The circle has one size, so its letter must not grow out of it.
                    AuthorAvatar(id: nil, name: name, avatarUrl: nil)
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    Text(name).bwFont(.body).foregroundStyle(.bwText)
                }
                .accessibilityElement(children: .combine)
            }
            Text(VisitorNote.members).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
    }
}
