import SwiftUI

extension PublicWallDataSource {
    /// Keep the visitor's display string verbatim. Account ids and avatar fields are deliberately not decoded.
    func decodeComments(_ data: Data) throws -> CommentsDocument {
        let document = try DocumentDecoder.decode(VisitorComments.self, from: data)
        return CommentsDocument(v: document.v, wallId: document.wallId, comments: document.comments.map(\.row))
    }

    private struct VisitorComments: Decodable {
        let v: Int
        let wallId: UUID
        let comments: [Comment]
    }

    private struct Comment: Decodable {
        struct Author: Decodable {
            let name: String
            let hidden: Bool?
            let isHidden: Bool?
        }

        let id: UUID
        let boulderId: UUID
        let author: Author
        let text: String?
        let createdAt: Date
        let hidden: Bool?
        let isHidden: Bool?

        var row: CommentsDocumentComment {
            let skeleton = author.hidden == true || author.isHidden == true || hidden == true || isHidden == true
                || text == nil
            return CommentsDocumentComment(
                id: id, boulderId: boulderId,
                author: FeedActor(id: nil, name: author.name, hasAvatar: false, avatarSha: nil),
                text: skeleton ? "" : text ?? "", createdAt: createdAt, isVisitorSkeleton: skeleton)
        }
    }
}

/// A skeleton has no text to copy, search or announce. It still occupies its place in the conversation.
struct PublicCommentRow: View {
    let comment: CommentsDocumentComment

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.m) {
                Text(comment.author.name)
                    .bwFont(.button)
                    .foregroundStyle(.bwTextHeading)
                if comment.isVisitorSkeleton == true {
                    BWBadge(text: "hidden", kind: .info)
                }
                Spacer(minLength: 0)
                Text(RelativeTime.text(comment.createdAt))
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
            }
            if comment.isVisitorSkeleton == true {
                Capsule()
                    .fill(.bwBorderLight)
                    .frame(maxWidth: 180, minHeight: 10, maxHeight: 10)
                    .accessibilityHidden(true)
            } else {
                Text(comment.text)
                    .bwFont(.body)
                    .foregroundStyle(.bwText)
            }
        }
        .padding(BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
        .accessibilityElement(children: .combine)
    }
}
