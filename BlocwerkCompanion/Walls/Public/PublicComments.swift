import SwiftUI

/// A comment of a visit to a public wall, as the server writes it: the author is the visit's pseudonym with `hidden` set,
/// and a hidden author's comment has no text, only a skeleton width (1, 2 or 3). No account id comes with it.
struct VisitorComment: Decodable, Equatable, Sendable {
    let author: VisitorAuthor
    let id: UUID?
    let text: String?
    let at: Date?
    let skeleton: Int?

    /// A skeleton is drawn when the server sent no text.
    var isSkeleton: Bool {
        text == nil
    }

    /// The width of the placeholder bar: one of the server's three widths, nothing finer.
    var skeletonWidth: CGFloat {
        switch skeleton {
        case 1: 80
        case 3: 220
        default: 150
        }
    }
}

/// Shows a visitor's comment as received. A skeleton has no text to copy, search or announce.
struct VisitorCommentRow: View {
    let comment: VisitorComment
    let visitor: PublicVisitorAPI
    let boulderId: UUID

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.m) {
                VisitorAvatar(author: comment.author, boulderId: boulderId, visitor: visitor, size: 28)
                Text(comment.author.name)
                    .bwFont(.button)
                    .foregroundStyle(.bwTextHeading)
                if comment.author.hidden {
                    BWBadge(text: "hidden", kind: .info)
                }
                Spacer(minLength: 0)
                if let at = comment.at {
                    Text(RelativeTime.text(at))
                        .bwFont(.caption)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            if let text = comment.text {
                Text(text)
                    .bwFont(.body)
                    .foregroundStyle(.bwText)
            } else {
                Capsule()
                    .fill(.bwBorderLight)
                    .frame(width: comment.skeletonWidth, height: 10)
                    .accessibilityHidden(true)
            }
        }
        .padding(BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
        .accessibilityElement(children: .combine)
    }
}
