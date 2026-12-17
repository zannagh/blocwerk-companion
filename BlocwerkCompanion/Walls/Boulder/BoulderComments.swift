import SwiftUI

/// A boulder's comments, newest first: the form to write one, the reader's comments still being sent, then author,
/// time and text, ten at a time with "Load more" as on the web. Without the comments document it says they are not
/// available, never that there are none.
struct BoulderComments: View {
    let wallId: UUID
    let comments: [CommentsDocumentComment]
    let isSaved: Bool
    var pending: [QueuedMark] = []
    /// Posts a comment; nil where none may be written (a draft).
    var post: ((String) -> Void)?
    /// The reader, whose own comments can be deleted.
    var readerId: UUID?
    var delete: ((CommentsDocumentComment) -> Void)?
    /// Why the instance refused the reader's last comment here (a prohibited word, for one); nil when it did not.
    var refusal: String?

    /// How many are shown; "Load more" adds a page (the web's `CommentList`).
    @State private var window = Self.pageSize
    @Environment(\.wallGates) private var gates
    @Environment(ModerationStore.self) private var moderation

    static let pageSize = 10

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text("Comments")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            if let post {
                CommentComposer(post: post)
            } else if gates.offersCommentSignIn {
                SignInPrompt(action: "comment")
            }
            if let refusal {
                BWNotice(text: "Your comment was not posted: \(refusal)", kind: .warning)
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
                ForEach(shown.prefix(window)) { comment in
                    CommentRow(comment: comment, wallId: wallId, delete: canDelete(comment) ? { delete?(comment) } : nil)
                }
                if shown.count > window {
                    Button("Load more") { window += Self.pageSize }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                }
            }
        }
    }

    /// The comments, newest first, without those whose delete waits in the queue, those the reader reported and those
    /// of people they blocked.
    private var shown: [CommentsDocumentComment] {
        let deleting = Set(pending.compactMap { mark -> UUID? in
            if case .deleteComment(let id) = mark.action {
                return id
            }
            return nil
        })
        return Self.newestFirst(moderation.visible(comments).filter { !deleting.contains($0.id) })
    }

    /// The document lists them oldest first; the page shows the newest on top.
    static func newestFirst(_ comments: [CommentsDocumentComment]) -> [CommentsDocumentComment] {
        comments.enumerated().sorted { ($0.element.createdAt, $0.offset) > ($1.element.createdAt, $1.offset) }.map(\.element)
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
