import SwiftUI

/// A boulder of a day: its grade, the best result and the tries.
struct BoulderSummaryRow: View {
    let boulder: BoulderAttemptSummary

    @Environment(\.prefersFontGrades) private var prefersFont

    var body: some View {
        SummaryRow(name: boulder.shownName(usesFont: prefersFont)) {
            if let grade = boulder.shownGrade {
                Text(grade)
                    .bwFont(.chip)
                    .foregroundStyle(.bwOnAccent)
                    .padding(.horizontal, BWSpace.s)
                    .padding(.vertical, 1)
                    .background(.bwAccentFill, in: .rect(cornerRadius: 3))
            }
            ResultBadge(result: boulder.bestResult)
            if let laps = boulder.laps {
                Text(LapGrades.count(laps))
            }
            if let tries = ActivityFormat.tries(boulder.attemptCount, of: boulder.isByGrade ? "climbs" : "tries") {
                Text(tries)
            }
        }
    }
}
