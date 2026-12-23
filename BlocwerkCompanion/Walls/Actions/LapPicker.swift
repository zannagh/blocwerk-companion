import SwiftUI

/// How many laps of a circuit were climbed, each number with the grade it counts at, as the web's `LapPicker`.
struct LapPicker: View {
    @Binding var laps: Int
    let grade: String?
    let lapGrades: [String]?

    var body: some View {
        HStack(spacing: BWSpace.l) {
            Text("Laps")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .accessibilityHidden(true)
            BWSelectField(
                title: "Laps", value: LapGrades.choice(laps, grade: grade, lapGrades: lapGrades), selection: $laps
            ) {
                ForEach(1...LapGrades.maxLoggedLaps, id: \.self) { choice in
                    Text(LapGrades.choice(choice, grade: grade, lapGrades: lapGrades)).tag(choice)
                }
            }
        }
    }
}
