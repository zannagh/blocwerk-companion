import SwiftUI

/// One comment: the author's initial in a circle, their name, when, and the text.
struct CommentRow: View {
    let comment: CommentsDocumentComment

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.m) {
                AuthorLink(author: comment.author) {
                    HStack(spacing: BWSpace.m) {
                        Text(initial)
                            .bwFont(.chip)
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(.bwSecondaryTint, in: .circle)
                            .accessibilityHidden(true)
                        Text(comment.author.name)
                            .bwFont(.button)
                            .foregroundStyle(.bwTextHeading)
                    }
                }
                Spacer(minLength: 0)
                Text(RelativeTime.text(comment.createdAt))
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
            }
            Text(comment.text)
                .bwFont(.body)
                .foregroundStyle(.bwText)
        }
        .padding(BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
        .accessibilityElement(children: .combine)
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
