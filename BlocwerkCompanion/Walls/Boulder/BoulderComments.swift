import SwiftUI

/// A boulder's comments, newest first: the form to write one, the reader's comments still being sent, then author,
/// time and text. Without the comments document it says they are not available, never that there are none.
struct BoulderComments: View {
    let comments: [CommentsDocumentComment]
    let isSaved: Bool
    var pending: [QueuedMark] = []
    /// Posts a comment; nil where none may be written (a draft).
    var post: ((String) -> Void)?
    /// The reader, whose own comments can be deleted.
    var readerId: UUID?
    var delete: ((CommentsDocumentComment) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text("Comments")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            if let post {
                CommentComposer(post: post)
            }
            ForEach(pendingTexts, id: \.self) { text in
                PendingCommentRow(text: text)
            }
            if !isSaved {
                BWNotice(text: "Comments are not available for this wall.", kind: .info)
            } else if shown.isEmpty && pendingTexts.isEmpty {
                Text("No comments yet.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.m)
            } else {
                ForEach(shown) { comment in
                    CommentRow(comment: comment, delete: canDelete(comment) ? { delete?(comment) } : nil)
                }
            }
        }
    }

    /// The comments without those whose delete waits in the queue.
    private var shown: [CommentsDocumentComment] {
        let deleting = Set(pending.compactMap { mark -> UUID? in
            if case .deleteComment(let id) = mark.action {
                return id
            }
            return nil
        })
        return comments.filter { !deleting.contains($0.id) }
    }

    private func canDelete(_ comment: CommentsDocumentComment) -> Bool {
        delete != nil && readerId != nil && comment.author.id == readerId
    }

    private var pendingTexts: [String] {
        pending.compactMap { mark in
            if case .addComment(let text, _) = mark.action {
                return text
            }
            return nil
        }
    }
}
