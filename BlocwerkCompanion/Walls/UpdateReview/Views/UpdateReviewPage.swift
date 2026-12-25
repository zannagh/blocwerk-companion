import SwiftUI

/// "Review the update" as a sheet over the wall.
struct UpdateReviewPage: View {
    let wallId: UUID
    let runId: UUID

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            UpdateReviewContent(wallId: wallId, runId: runId)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                }
        }
        .accessibilityAction(.escape) { dismiss() }
    }
}
