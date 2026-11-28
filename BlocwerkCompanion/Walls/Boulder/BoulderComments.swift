import SwiftUI

/// A boulder's comments, newest first, read-only: author, time and text. Without the comments document it says
/// they are not available, never that there are none.
struct BoulderComments: View {
    let comments: [CommentsDocumentComment]
    let isSaved: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            Text("Comments")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            if !isSaved {
                BWNotice(text: "Comments are not available for this wall.", kind: .info)
            } else if comments.isEmpty {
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
}
