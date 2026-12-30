import SwiftUI

/// One boulder of a section: the colour to look for, its name, the reader's own result and its grade.
struct SectionBoulderRow: View {
    let boulder: SectionBoulder
    /// The row leads to the boulder's page.
    var opens = false
    /// The disputed grades of the list.
    var marks = GradeMarks()
    /// How many climbers said what the list is filtered to; 0 for no line.
    var climbers = 0

    @Environment(\.gradeReader) private var reader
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
                if let shown = reader.shown(grade: boulder.grade, level: boulder.level) {
                    let level = reader.level(boulder.level)
                    BWGradePill(grade: shown, isLevel: level != nil)
                        // The bubble says a plain grade: it stands beside no level name, as on the web.
                        .disputeMark(level != nil ? nil : marks.on(
                            reader.plain(grade: boulder.grade, level: nil) ?? shown,
                            boulder: boulder.id, lapGrades: nil))
                }
                if opens {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.bwTextSecondary)
                        .accessibilityHidden(true)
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
            if climbers > 0 {
                Text(climbers == 1 ? "1 climber" : "\(climbers) climbers")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
    }

    /// The colour in words, unless the boulder is called by it, its rule, and whether it was taken down.
    static func facts(of boulder: SectionBoulder) -> String? {
        facts(holdColor: boulder.holdColor, name: boulder.name, rule: boulder.rule, isTakenDown: boulder.isTakenDown)
    }

    static func facts(holdColor: String?, name: String, rule: String?, isTakenDown: Bool) -> String? {
        let color = holdColor.map(SectionColor.name)
        let facts = [color == name ? nil : color, rule, isTakenDown ? "Taken down" : nil]
            .compactMap(\.self).filter { !$0.isEmpty }
        return facts.isEmpty ? nil : facts.joined(separator: " · ")
    }
}
