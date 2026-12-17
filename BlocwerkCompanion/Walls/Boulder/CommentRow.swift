import SwiftUI

/// One comment: the author's picture (or their initial in a circle), their name, when, and the text.
struct CommentRow: View {
    let comment: CommentsDocumentComment
    /// The wall it is on, for its report and its author's profile.
    var wallId: UUID?
    /// Deletes it; set only on the reader's own comments.
    var delete: (() -> Void)?
    /// A wall admin's delete of someone else's comment, in its menu.
    var adminDelete: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.m) {
                AuthorLink(author: comment.author, wallId: wallId) {
                    HStack(spacing: BWSpace.m) {
                        avatar
                        Text(comment.author.name)
                            .bwFont(.button)
                            .foregroundStyle(.bwTextHeading)
                    }
                }
                Spacer(minLength: 0)
                Text(RelativeTime.text(comment.createdAt))
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
                if let delete {
                    Button("Delete this comment", systemImage: "xmark", action: delete)
                        .labelStyle(.iconOnly)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.bwTextSecondary)
                        .frame(width: 32, height: 32)
                } else if let report {
                    // VoiceOver reaches it as the row's actions.
                    ModerationMenu(target: report, removeForEveryone: adminDelete)
                        .accessibilityHidden(true)
                }
            }
            Text(comment.text)
                .bwFont(.body)
                .foregroundStyle(.bwText)
        }
        .padding(BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
        .accessibilityElement(children: delete == nil ? .combine : .contain)
        .moderationContextMenu(report, removeForEveryone: adminDelete)
    }

    /// What its menu reports: the comment, by its author where the reader may see who it is.
    private var report: ReportTarget? {
        wallId.map { wallId in
            ReportTarget(
                kind: .comment, targetId: comment.id, wallId: wallId,
                author: comment.author.id.map { ReportAuthor(id: $0, name: comment.author.name) })
        }
    }

    /// The author's picture where they have one (`GET /api/users/{id}/avatar`, as the web's `UserAvatar`).
    @ViewBuilder
    private var avatar: some View {
        if comment.author.hasAvatar, let id = comment.author.id {
            AccountAvatar(
                account: Account(
                    id: id, displayName: comment.author.name, email: nil, avatarUrl: "/api/users/\(WallPaths.id(id))/avatar",
                    keyName: ""),
                size: 28, revision: comment.author.avatarSha?.hashValue ?? 0)
        } else {
            Text(initial)
                .bwFont(.chip)
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(.bwSecondaryTint, in: .circle)
                .accessibilityHidden(true)
        }
    }

    /// The name's initial; none for a member the reader may not see or an empty name.
    private var initial: String {
        let name = comment.author.name.trimmingCharacters(in: .whitespaces)
        if name.isEmpty || (comment.author.id == nil && name == "A member") {
            return ""
        }
        return String(name.prefix(1))
    }
}
