import SwiftUI

/// What went on at a public wall, or on one of its boulders, for a visitor.
struct VisitorActivityCard: View {
    let rows: [VisitorActivity]
    /// On the wall's page a row names the boulder and says how it went on a chip; on the boulder's page neither is needed.
    let onWall: Bool

    @Environment(\.prefersFontGrades) private var prefersFont
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        BWCard(title: onWall ? "Latest activity" : "Activity") {
            if rows.isEmpty {
                Text("No activity yet.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            // A row has no id: one would point at a person.
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in line(row) }
            if onWall {
                Text(VisitorNote.madeUpNames).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
    }

    private func line(_ row: VisitorActivity) -> some View {
        // With the largest text the sentence needs the whole width.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.xs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: BWSpace.m))
        return layout {
            if onWall {
                chip(row)
            }
            Text(row.line(onWall: onWall, usesFont: prefersFont))
                .bwFont(.secondary)
                .foregroundStyle(.bwText)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(VisitorNote.day(row.on))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func chip(_ row: VisitorActivity) -> some View {
        let tone = ActivityText.tone(row.type)
        return Text(row.chip)
            .bwFont(.chip)
            .foregroundStyle(tone?.foreground ?? .bwTextSecondary)
            .padding(.horizontal, BWSpace.s)
            .padding(.vertical, BWSpace.xxs)
            .background(tone?.background ?? .bwBgSurfaceAlt, in: .capsule)
    }
}
