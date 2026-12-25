import SwiftUI

/// The rule chips under the photo: kickboard and footholds; under them a circuit's grades.
struct BoulderRuleChips: View {
    let boulder: BouldersDocumentBoulder
    var marks = GradeMarks()

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            // Beside each other where both fit in one line, else below each other.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { chips }
                VStack(alignment: .leading, spacing: BWSpace.m) { chips }
            }
            LapGradeTable(grade: boulder.grade, lapGrades: boulder.lapGrades, boulderId: boulder.id, marks: marks)
        }
    }

    @ViewBuilder
    private var chips: some View {
        chip(
            boulder.kickboardFootholdsOn ? "All kickboard holds are on" : "Kickboard holds are off",
            isOn: boulder.kickboardFootholdsOn)
        chip(boulder.handsFollowFeet ? "Hands follow feet" : "Dedicated footholds", isOn: boulder.handsFollowFeet)
    }

    private func chip(_ text: String, isOn: Bool) -> some View {
        Text(text)
            .bwFont(.caption)
            .foregroundStyle(isOn ? Color.bwText : .bwTextSecondary)
            .padding(.vertical, BWSpace.xs)
            .padding(.horizontal, BWSpace.l)
            .background(.bwBgSurface, in: shape)
            .overlay { shape.strokeBorder(.bwBorder) }
    }

    /// Round ends in one line of usual text, and corners that keep clear of the words in more or larger lines.
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 14) }
}
