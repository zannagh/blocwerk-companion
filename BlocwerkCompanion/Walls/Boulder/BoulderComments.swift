import SwiftUI

/// A boulder's comments, newest first: the form to write one, the reader's comments still being sent, then author,
/// time and text, ten at a time with "Load more" as on the web. Without the comments document it says they are not
/// available, never that there are none.
struct BoulderComments: View {
    let place: BoulderPlace
    let comments: [CommentsDocumentComment]
    let isSaved: Bool
    var pending: [QueuedMark] = []
    /// The ids of waiting writes the instance holds back until the account agrees to the community rules.
    var waitingForRules: Set<UUID> = []
    /// Posts a comment; nil where none may be written (a draft).
    var post: ((String) -> Void)?
    /// The reader, whose own comments can be deleted.
    var readerId: UUID?
    var delete: ((CommentsDocumentComment) -> Void)?
    /// Why the instance refused the reader's last comment here (a prohibited word, for one); nil when it did not.
    var refusal: String?
    /// The reader administers the wall: they may delete anyone's comment, which needs a connection. In a gym it is
    /// whoever moderates there, and the delete waits in the queue like the reader's own.
    var isWallAdmin = false
    /// Reads the comments again after an admin delete.
    var reload: () async -> Void = {}
    /// A draft gives a visitor no button to comment.
    var isDraft = false

    /// How many are shown; "Load more" adds a page (the web's `CommentList`).
    @State private var window = Self.pageSize
    @Environment(\.wallGates) private var gates
    @Environment(ModerationStore.self) private var moderation
    @Environment(InstanceStore.self) private var instances
    @Environment(AuthStore.self) private var auth
    @State private var removing: CommentsDocumentComment?
    @State private var removeFailure: String?

    static let pageSize = 10

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text("Comments")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            if post != nil, auth.mustAgreeToTerms {
                TermsRequiredButton(action: "comment")
            } else if let post {
                CommentComposer(post: post)
            } else if gates.offersCommentSignIn {
                VisitorBoulderButtons(part: .comment, isDraft: isDraft)
            }
            if let removeFailure {
                BWNotice(text: removeFailure, kind: .warning)
            }
            if let refusal {
                BWNotice(text: "Your comment was not posted: \(refusal)", kind: .warning)
            }
            ForEach(pendingComments, id: \.id) { comment in
                PendingCommentRow(text: comment.text, waitsForRules: waitingForRules.contains(comment.id))
            }
            if !isSaved {
                BWNotice(text: "Comments are not available \(place.isInGym ? "here" : "for this wall").", kind: .info)
            } else if shown.isEmpty && pendingComments.isEmpty {
                Text("No comments yet.")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.m)
            } else {
                ForEach(shown.prefix(window)) { comment in
                    CommentRow(
                        comment: comment, place: place, delete: canDelete(comment) ? { delete?(comment) } : nil,
                        adminDelete: isWallAdmin && !canDelete(comment) ? { removing = comment } : nil)
                }
                if shown.count > window {
                    Button("Load more") { window += Self.pageSize }
                        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
                }
            }
        }
        .confirmationDialog(
            "Delete this comment for everyone?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
            titleVisibility: .visible, presenting: removing
        ) { comment in
            Button("Delete", role: .destructive) { Task { await removeForEveryone(comment) } }
        } message: { comment in
            Text(place.isInGym
                ? "\(comment.author.name)'s comment is removed for everyone."
                : "\(comment.author.name)'s comment is removed from the wall. Admins see it in the wall's activity log.")
        }
    }

    /// A wall admin's delete of someone else's comment: straight to the instance, then the comments are read again.
    private func removeForEveryone(_ comment: CommentsDocumentComment) async {
        removing = nil
        guard !place.isInGym else {
            delete?(comment)
            return
        }
        guard let service = WallModerationServices.current(instances: instances) else {
            return
        }
        do {
            try await service.deleteComment(wallId: place.wallId, commentId: comment.id)
            removeFailure = nil
            await reload()
        } catch {
            removeFailure = ModerationServices.message(for: error, doing: "delete the comment")
            await reload()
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

    private var pendingComments: [(id: UUID, text: String)] {
        pending.compactMap { mark in
            if case .addComment(let text, _) = mark.action {
                return (mark.id, text)
            }
            return nil
        }
    }
}
