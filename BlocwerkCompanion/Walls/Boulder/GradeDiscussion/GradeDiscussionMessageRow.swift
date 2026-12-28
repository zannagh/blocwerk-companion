import SwiftUI

/// One message of a grade discussion: picture, name, a "Setter" chip for who decides, when, and its menu.
struct GradeDiscussionMessageRow: View {
    let message: GradeDiscussionMessage
    let place: BoulderPlace
    /// Deletes it; nil where it can't be deleted (a closed round).
    var delete: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            HStack(spacing: BWSpace.m) {
                AuthorAvatar(
                    id: message.authorId, name: message.authorName,
                    avatarUrl: message.hasAvatar ? message.authorId.map { "/api/users/\(WallPaths.id($0))/avatar" } : nil,
                    size: 24)
                Text(message.authorName)
                    .bwFont(.button)
                    .foregroundStyle(.bwTextHeading)
                    .lineLimit(1)
                if message.isDecider {
                    BWChip(text: "Setter")
                }
                Spacer(minLength: 0)
                Text(RelativeTime.text(message.createdAt))
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
                menu
            }
            Text(message.text)
                .bwFont(.body)
                .foregroundStyle(.bwText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .moderationContextMenu(report)
    }

    @ViewBuilder
    private var menu: some View {
        if message.canDelete, let delete {
            Button("Delete this message", systemImage: "xmark", action: delete)
                .labelStyle(.iconOnly)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.bwTextSecondary)
                .frame(width: 32, height: 32)
        } else if let report {
            ModerationMenu(target: report)
        }
    }

    /// What its menu reports: the message, by its author where the reader may see who it is.
    private var report: ReportTarget? {
        ReportTarget(
            kind: .disputeMessage, targetId: message.id, wallId: place.reportWallId,
            author: message.authorId.map { ReportAuthor(id: $0, name: message.authorName) }, isInGym: place.isInGym)
    }
}
