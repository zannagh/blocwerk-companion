import SwiftUI

/// One comment: the author's picture (or their initial in a circle), their name, when, and the text.
struct CommentRow: View {
    let comment: CommentsDocumentComment
    /// Where its boulder is, for its report and its author's profile.
    var place: BoulderPlace?
    /// Deletes it; set only on the reader's own comments.
    var delete: (() -> Void)?
    /// A wall admin's delete of someone else's comment, in its menu.
    var adminDelete: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.m) {
                AuthorLink(author: comment.author, wallId: place?.reportWallId) {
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
        place.map { place in
            ReportTarget(
                kind: .comment, targetId: comment.id, wallId: place.reportWallId,
                author: comment.author.id.map { ReportAuthor(id: $0, name: comment.author.name) }, isInGym: place.isInGym)
        }
    }

    /// The author's picture where they have one (`GET /api/users/{id}/avatar`).
    private var avatar: AuthorAvatar {
        let author = comment.author
        return AuthorAvatar(
            id: author.id, name: author.name,
            avatarUrl: author.hasAvatar ? author.id.map { "/api/users/\(WallPaths.id($0))/avatar" } : nil,
            revision: author.avatarSha?.hashValue ?? 0)
    }
}
