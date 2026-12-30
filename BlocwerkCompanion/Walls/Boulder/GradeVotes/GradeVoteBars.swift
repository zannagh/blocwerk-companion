import SwiftUI

/// The votes on one grade as columns, the set grade with a dashed line.
struct GradeVoteBars: View {
    let block: GradeVoteBlock
    /// Not drawn among levels, which the average is no one of.
    var average: GradeAverage?
    var levels: GradeLevelVotes?
    var gym: GymVoteContext?

    @ScaledMetric(relativeTo: .footnote) private var columnWidth = 56.0

    var body: some View {
        let columns = levels.map { GradeVoteColumns.columns($0, offered: gym?.offered ?? []) }
            ?? GradeVoteColumns.columns(block, isOpenTop: gym?.isOpenTop == true)
        let average = levels == nil ? average : nil
        let most = columns.map(\.count).max() ?? 1
        let place = GradeVoteColumns.place(columns, score: average?.score ?? 0)
        HStack(alignment: .bottom, spacing: BWSpace.s) {
            ForEach(Array(columns.enumerated()), id: \.offset) { at, column in
                let isLine = average != nil && at == place.column
                bar(column, share: Double(column.count) / Double(most), average: average, towards: isLine ? place.towards : nil)
                    .frame(maxWidth: columnWidth)
                    // The line reaches into the next column.
                    .zIndex(isLine ? 1 : 0)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Votes: \(GradeVoteColumns.inWords(columns))")
    }

    /// `towards` places the average's line from this column's centre; nil in the other columns.
    private func bar(_ column: GradeVoteColumn, share: Double, average: GradeAverage?, towards: Double?) -> some View {
        VStack(spacing: BWSpace.xs) {
            if let average {
                GradeAverageCaption(label: towards == nil ? nil : average.label, towards: towards ?? 0, spacing: BWSpace.s)
            }
            Text("\(column.count)")
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
            GeometryReader { track in
                UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
                    .fill(column.isSet ? Color.bwTextSecondary.opacity(0.55) : .bwSecondaryTint)
                    .frame(width: track.size.width * 0.7, height: max(track.size.height * share, 4))
                    .frame(width: track.size.width, height: track.size.height, alignment: .bottom)
                if column.isSet {
                    Path { path in
                        path.move(to: CGPoint(x: track.size.width / 2, y: 0))
                        path.addLine(to: CGPoint(x: track.size.width / 2, y: track.size.height))
                    }
                    .stroke(Color.bwAccent, style: StrokeStyle(lineWidth: 2, dash: [5, 3]))
                }
            }
            .frame(height: 64)
            .overlay {
                if let towards {
                    GradeAverageLine(towards: towards, spacing: BWSpace.s)
                }
            }
            Text(column.label)
                .bwFont(.chip)
                .foregroundStyle(column.isSet ? Color.bwAccent : .bwText)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }
}
