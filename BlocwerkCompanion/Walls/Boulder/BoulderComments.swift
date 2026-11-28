import SwiftUI

/// A boulder's comments, newest first: the form to write one, the reader's comments still being sent, then author,
/// time and text. Without the comments document it says they are not available, never that there are none.
struct BoulderComments: View {
    let comments: [CommentsDocumentComment]
    let isSaved: Bool
    var pending: [QueuedMark] = []
    /// Posts a comment; nil where none may be written (a draft).
    var post: ((String) -> Void)?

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
            } else if comments.isEmpty && pendingTexts.isEmpty {
                Text("No comments yet.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.m)
            } else {
                ForEach(comments) { CommentRow(comment: $0) }
            }
        }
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
