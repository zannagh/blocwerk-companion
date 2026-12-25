import SwiftUI

/// The leaderboard as a visitor of a public wall gets it: names, hardest send and score, best first.
struct VisitorLeaderboardCard: View {
    /// Nil where the owner has not switched it on for visitors.
    let rows: [VisitorScore]?

    @Environment(\.prefersFontGrades) private var prefersFont
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        BWCard(title: "Leaderboard") {
            if let rows {
                if rows.isEmpty {
                    note("No scores yet.")
                } else if typeSize.isAccessibilitySize {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in tall(row) }
                } else {
                    table(rows)
                }
                note(VisitorNote.scores)
            } else {
                note(VisitorNote.leaderboard)
            }
        }
    }

    private func table(_ rows: [VisitorScore]) -> some View {
        Grid(alignment: .leading, horizontalSpacing: BWSpace.l, verticalSpacing: BWSpace.l) {
            GridRow {
                Text("Name").frame(maxWidth: .infinity, alignment: .leading)
                Text("Hardest send").gridColumnAlignment(.trailing)
                Text("Score").gridColumnAlignment(.trailing)
            }
            .bwFont(.caption)
            .foregroundStyle(.bwTextSecondary)
            .accessibilityHidden(true)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    Text(row.name)
                        .accessibilityLabel(spoken(row))
                    Text(grade(row) ?? "").accessibilityHidden(true)
                    Text(verbatim: "\(row.score)").accessibilityHidden(true)
                }
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .monospacedDigit()
            }
        }
    }

    /// With the largest text three columns have no room.
    private func tall(_ row: VisitorScore) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            Text(row.name).foregroundStyle(.bwText)
            Text([grade(row).map { "Hardest send \($0)" }, "Score \(row.score)"].compactMap(\.self).joined(separator: " · "))
                .foregroundStyle(.bwTextSecondary)
        }
        .bwFont(.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(row))
    }

    private func grade(_ row: VisitorScore) -> String? {
        row.hardestSend.map { GradeScale.label($0, usesFont: prefersFont) }
    }

    private func spoken(_ row: VisitorScore) -> String {
        "\(row.name), hardest send \(grade(row) ?? "none"), score \(row.score)"
    }

    private func note(_ text: String) -> some View {
        Text(text).bwFont(.small).foregroundStyle(.bwTextSecondary)
    }
}
