import SwiftUI

/// What others say while the setters have not decided: the bars and, for who decides, their two buttons.
struct GradeVoteDispute: View {
    let block: GradeVoteBlock
    let leading: GradeLabel
    let average: GradeAverage?
    let isBusy: Bool
    /// The new grade, or nil to keep the set one.
    let decide: (String?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(GradeVoteWords.heading(block))
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            GradeVoteBars(block: block, average: average)
            if let average {
                GradeAverageKey(label: average.label, isOwn: block.canVote)
            } else {
                Text(block.setLabel == nil
                    ? "This boulder has no grade yet." : "The dashed line is the setter's grade. It counts as one vote.")
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            if block.canDecide {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: BWSpace.m) { buttons }
                    VStack(spacing: BWSpace.m) { buttons }
                }
                .disabled(isBusy)
            }
        }
        .padding(BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorder) }
    }

    @ViewBuilder
    private var buttons: some View {
        Button(GradeVoteWords.move(block, to: leading)) { decide(leading.grade) }
            .buttonStyle(BWPrimaryButtonStyle(compact: true, fullWidth: true))
        Button(GradeVoteWords.keep(block)) { decide(nil) }
            .buttonStyle(BWSecondaryButtonStyle(compact: true, fullWidth: true))
    }
}
