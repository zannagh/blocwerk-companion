import SwiftUI

/// How many items stay open for the look-over after Apply (the number the look-over will show), and how many are answered.
struct ReviewOpenLine: View {
    let counts: ReviewCounts

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            Text(ReviewCopy.openLine(counts.open)).bwFont(.secondary).foregroundStyle(.bwText)
            Text("\(counts.answered) of \(counts.total) answered.").bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
