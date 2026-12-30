import SwiftUI

/// The colour, name and grade of a section's boulder, its facts and why something is not offered.
struct SectionBoulderHead: View {
    let boulder: SectionBoulderDetail
    let note: SectionBoulderNote?
    /// The mark on a disputed grade.
    var marks = GradeMarks()
    /// A visitor cannot report.
    var offersReport = true

    @Environment(\.gradeReader) private var reader
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: BWSpace.m) {
                    title
                    HStack(spacing: BWSpace.m) { trailing }
                }
            } else {
                HStack(spacing: BWSpace.m) {
                    title
                    Spacer(minLength: 0)
                    trailing
                }
            }
            if let about = reader.about(boulder.level, grade: boulder.grade) {
                Text(about).bwFont(.secondary).foregroundStyle(.bwText)
            }
            if !facts.isEmpty {
                Text(facts).bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
        }
        switch note {
        case .text(let text): BWNotice(text: text)
        case .agreeToRules: TermsRequiredButton(action: "log, rate and comment")
        case nil: EmptyView()
        }
    }

    private var title: some View {
        HStack(spacing: BWSpace.xl) {
            HoldColorDot(color: boulder.holdColor, size: 28)
            Text(boulder.name)
                .bwFont(.pageTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private var trailing: some View {
        if let shown = reader.shown(grade: boulder.grade, level: boulder.level) {
            let level = reader.level(boulder.level)
            BWGradePill(grade: shown, isLevel: level != nil)
                // The bubble says a plain grade: it stands beside no level name, as on the web.
                .disputeMark(level != nil ? nil : marks.on(
                    reader.plain(grade: boulder.grade, level: nil) ?? shown,
                    boulder: boulder.id, lapGrades: nil))
        }
        if offersReport, !boulder.addedByMe, !boulder.isTakenDown {
            ModerationMenu(target: ReportTarget(kind: .boulder, targetId: boulder.id, wallId: nil, isInGym: true))
        }
    }

    /// What it looks like, since when it stands there, and who added it, where they are named in gyms.
    private var facts: String {
        [
            SectionBoulderRow.facts(
                holdColor: boulder.holdColor, name: boulder.name, rule: boulder.rule, isTakenDown: boulder.isTakenDown),
            boulder.setOn.map { "Set \(SectionSet.text($0))" },
            boulder.addedByMe ? "Added by you" : boulder.addedBy.map { "Added by \($0)" },
        ]
        .compactMap(\.self).filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
