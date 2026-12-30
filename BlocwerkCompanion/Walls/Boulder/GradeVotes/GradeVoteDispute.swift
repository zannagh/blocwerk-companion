import SwiftUI

/// What others say while the setters have not decided: the bars and, for who decides, their two buttons.
struct GradeVoteDispute: View {
    let block: GradeVoteBlock
    let leading: GradeLabel
    let average: GradeAverage?
    let isBusy: Bool
    var gym: GymVoteContext?
    /// The votes in the gym's own levels, for a reader who sees them.
    var levels: GradeLevelVotes?
    /// The new grade, or nil to keep the set one.
    let decide: (String?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(GradeVoteWords.heading(block))
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            GradeVoteBars(block: block, average: average, levels: levels, gym: gym)
            key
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
    private var key: some View {
        if isOpenTop {
            if let set = block.setLabel {
                note("The gym says only \"at least \(set)\", which is no vote.")
            }
            average.map { counts($0) }
        } else if let average, levels != nil {
            note("The dashed line is the gym's level. It counts as one vote.")
            counts(average)
        } else if let average {
            GradeAverageKey(label: average.label, isOwn: block.canVote)
        } else {
            note(block.setLabel == nil
                ? "This boulder has no grade yet." : "The dashed line is the setter's grade. It counts as one vote.")
        }
    }

    private var isOpenTop: Bool {
        gym?.isOpenTop == true
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .bwFont(.caption)
            .foregroundStyle(.bwTextSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }

    private func counts(_ average: GradeAverage) -> some View {
        Text("Until the setters decide, \(block.canVote ? "your" : "an") ascent counts as about \(average.label)"
            + "\(levels == nil ? "" : " for points").")
            .bwFont(.compactButton)
            .foregroundStyle(.bwText)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var buttons: some View {
        Button(GradeVoteWords.move(block, to: leading, in: levels)) { decide(leading.grade) }
            .buttonStyle(BWPrimaryButtonStyle(compact: true, fullWidth: true))
        Button(GradeVoteWords.keep(block, in: levels, isOpenTop: isOpenTop)) { decide(nil) }
            .buttonStyle(BWSecondaryButtonStyle(compact: true, fullWidth: true))
    }
}
