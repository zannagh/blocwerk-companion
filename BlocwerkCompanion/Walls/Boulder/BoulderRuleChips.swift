import SwiftUI

/// The rule chips under the photo: kickboard and footholds; under them a circuit's grades.
struct BoulderRuleChips: View {
    let boulder: BouldersDocumentBoulder
    var marks = GradeMarks()

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            HStack(spacing: BWSpace.m) {
                chip(
                    boulder.kickboardFootholdsOn ? "All kickboard holds are on" : "Kickboard holds are off",
                    isOn: boulder.kickboardFootholdsOn)
                chip(boulder.handsFollowFeet ? "Hands follow feet" : "Dedicated footholds", isOn: boulder.handsFollowFeet)
            }
            LapGradeTable(grade: boulder.grade, lapGrades: boulder.lapGrades, boulderId: boulder.id, marks: marks)
        }
    }

    private func chip(_ text: String, isOn: Bool) -> some View {
        Text(text)
            .bwFont(.caption)
            .foregroundStyle(isOn ? Color.bwText : .bwTextSecondary)
            .padding(.vertical, BWSpace.xs)
            .padding(.horizontal, BWSpace.l)
            .background(.bwBgSurface, in: .capsule)
            .overlay { Capsule().strokeBorder(.bwBorder) }
    }
}
