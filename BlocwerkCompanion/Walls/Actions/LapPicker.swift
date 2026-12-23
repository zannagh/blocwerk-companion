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
            Picker("Laps", selection: $laps) {
                ForEach(1...LapGrades.maxLoggedLaps, id: \.self) { choice in
                    Text(LapGrades.choice(choice, grade: grade, lapGrades: lapGrades)).tag(choice)
                }
            }
            .pickerStyle(.menu)
            .tint(.bwText)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.sm))
            .overlay { RoundedRectangle(cornerRadius: BWRadius.sm).strokeBorder(.bwBorder) }
        }
    }
}
