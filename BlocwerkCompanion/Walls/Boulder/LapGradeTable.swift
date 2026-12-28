import SwiftUI

/// A circuit's grades on the boulder page, one entry per number of laps. Draws nothing for any other boulder.
struct LapGradeTable: View {
    let grade: String?
    let lapGrades: [String]?
    var boulderId = UUID()
    var marks = GradeMarks()

    var body: some View {
        if let lapGrades, !lapGrades.isEmpty {
            FlowRow(spacing: 14, isCentered: true) {
                ForEach(1...(lapGrades.count + 1), id: \.self) { laps in
                    entry(laps, LapGrades.grade(grade, lapGrades: lapGrades, laps: laps) ?? "?")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Grades by laps")
        }
    }

    private func entry(_ laps: Int, _ counted: String) -> some View {
        let mark = marks.onLap(counted, boulder: boulderId, lap: laps)
        return HStack(spacing: BWSpace.s) {
            Text(LapGrades.count(laps))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
            Text(counted)
                .bwFont(.chip)
                .foregroundStyle(.bwOnAccent)
                .padding(.horizontal, BWSpace.s)
                .padding(.vertical, 1)
                .background(.bwAccentFill, in: .rect(cornerRadius: 3))
                .disputeMark(mark, overlap: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(LapGrades.count(laps)), \(mark?.spoken ?? "grade \(counted)")")
    }
}
