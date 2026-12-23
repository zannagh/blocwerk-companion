import SwiftUI

/// One boulder of a section: the colour to look for, its name, the reader's own result and its grade.
struct SectionBoulderRow: View {
    let boulder: SectionBoulder

    @Environment(\.prefersFontGrades) private var prefersFont
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        layout {
            HStack(spacing: BWSpace.xl) {
                HoldColorDot(color: boulder.holdColor, size: 34)
                name
                Spacer(minLength: 0)
            }
            HStack(spacing: BWSpace.xl) {
                if let best = boulder.myBest {
                    ResultBadge(result: best.rawValue)
                }
                if let grade = boulder.grade, !grade.isEmpty {
                    BWGradePill(grade: GradeScale.label(grade, usesFont: prefersFont))
                }
            }
            .fixedSize()
        }
        .padding(BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorderLight) }
        .accessibilityElement(children: .combine)
    }

    /// With large text the result and the grade stand under the name, which then has the width.
    private var layout: AnyLayout {
        textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.m))
            : AnyLayout(HStackLayout(spacing: BWSpace.m))
    }

    private var name: some View {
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
    }

    /// The colour in words, unless the boulder is called by it, its rule, and whether it was taken down.
    static func facts(of boulder: SectionBoulder) -> String? {
        let color = boulder.holdColor.map(SectionColor.name)
        let facts = [color == boulder.name ? nil : color, boulder.rule, boulder.isTakenDown ? "Taken down" : nil]
            .compactMap(\.self).filter { !$0.isEmpty }
        return facts.isEmpty ? nil : facts.joined(separator: " · ")
    }
}
