import SwiftUI

/// One boulder of a section: the colour to look for, its name, the reader's own result and its grade.
struct SectionBoulderRow: View {
    let boulder: SectionBoulder

    @Environment(\.prefersFontGrades) private var prefersFont

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            HoldColorDot(color: boulder.holdColor, size: 34)
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(boulder.name)
                    .bwFont(.itemName)
                    .foregroundStyle(.bwTextHeading)
                if let facts = Self.facts(of: boulder) {
                    Text(facts)
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            Spacer(minLength: 0)
            if let best = boulder.myBest {
                ResultBadge(result: best.rawValue)
            }
            if let grade = boulder.grade, !grade.isEmpty {
                BWGradePill(grade: GradeScale.label(grade, usesFont: prefersFont))
            }
        }
        .padding(BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
        .accessibilityElement(children: .combine)
    }

    /// The colour in words, unless the boulder is called by it, its rule, and whether it was taken down.
    static func facts(of boulder: SectionBoulder) -> String? {
        let color = boulder.holdColor.map(SectionColor.name)
        let facts = [color == boulder.name ? nil : color, boulder.rule, boulder.isTakenDown ? "Taken down" : nil]
            .compactMap(\.self).filter { !$0.isEmpty }
        return facts.isEmpty ? nil : facts.joined(separator: " · ")
    }
}
