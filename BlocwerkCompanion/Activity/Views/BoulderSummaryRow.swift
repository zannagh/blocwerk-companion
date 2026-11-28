import SwiftUI

/// A boulder of a day: its grade, the best result and the tries.
struct BoulderSummaryRow: View {
    let boulder: BoulderAttemptSummary

    var body: some View {
        SummaryRow(name: boulder.boulderName) {
            if let grade = boulder.grade, !grade.isEmpty {
                Text(grade)
                    .bwFont(.chip)
                    .foregroundStyle(.bwOnAccent)
                    .padding(.horizontal, BWSpace.s)
                    .padding(.vertical, 1)
                    .background(.bwAccent, in: .rect(cornerRadius: 3))
            }
            ResultBadge(result: boulder.bestResult)
            if let tries = ActivityFormat.tries(boulder.attemptCount) {
                Text(tries)
            }
        }
    }
}
