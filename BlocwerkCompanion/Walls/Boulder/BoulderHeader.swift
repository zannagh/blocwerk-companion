import SwiftUI

/// The boulder's title row (back, name, grade, the reader's result, badges) and its byline.
struct BoulderHeader: View {
    let boulder: BouldersDocumentBoulder
    let mine: MineMarks
    let wallId: UUID
    /// The instance's rule for the pencil (`boulder-meta`'s `canEdit`: creator, setter or wall admin); nil when it
    /// did not say, and the pencil shows as before (a refused save comes back on the page).
    var canEdit: Bool?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(spacing: BWSpace.m) {
                Button("Back", systemImage: "chevron.left") { dismiss() }
                    .buttonStyle(.bwIcon)
                Text(boulder.name)
                    .bwFont(.pageTitle)
                    .foregroundStyle(.bwTextHeading)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                if let grade = boulder.grade, !grade.isEmpty {
                    BWGradePill(grade: grade, isBadge: true)
                }
                BoulderMarkIcon(boulderId: boulder.id, mine: mine)
                Spacer(minLength: 0)
                // As on the web: a historic boulder is revised from its notice instead.
                if canEdit != false && !boulder.isHistoric {
                    NavigationLink(value: WallRoute.editBoulder(wallId: wallId, boulderId: boulder.id)) {
                        Image(systemName: "square.and.pencil")
                    }
                    .buttonStyle(.bwIcon)
                    .accessibilityLabel(boulder.isDraft ? "Edit draft" : "Revise boulder")
                }
            }
            HStack(spacing: BWSpace.s) {
                if boulder.isDraft {
                    BWBadge(text: "draft")
                }
                if boulder.isHistoric {
                    BWBadge(text: "historic", kind: .info)
                }
                if boulder.isArchived {
                    BWBadge(text: "archived", kind: .danger)
                }
                Text("by \(boulder.setBy) · \(RelativeTime.date(boulder.createdAt))")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }
}
