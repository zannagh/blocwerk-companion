import SwiftUI

/// The question after a log, or the vote given with Change.
struct GradeVoteAsk: View {
    let block: GradeVoteBlock
    let inBetween: Bool
    let isBusy: Bool
    /// The reader can't vote any more.
    var onlyTakesBack = false
    var gym: GymVoteContext?
    /// What was picked, or nil to take the vote back.
    let pick: (GradeVotePick?) -> Void

    @Environment(\.gradeReader) private var reader
    @State private var isChanging = false
    /// Chosen in the list and not sent yet: a choice alone sends nothing.
    @State private var other: GradeVoteChoice?

    private var offer: GradeVoteChoices {
        GradeVoteChoices(block: block, gym: gym, reader: reader, inBetween: inBetween)
    }

    var body: some View {
        if let mine = block.mine, onlyTakesBack || !isChanging {
            said(mine)
        } else {
            ask
        }
    }

    private func said(_ mine: GradeLabel) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) { saidParts(mine) }
            VStack(alignment: .leading, spacing: BWSpace.xs) { saidParts(mine) }
        }
    }

    @ViewBuilder
    private func saidParts(_ mine: GradeLabel) -> some View {
        Text(offer.said(mine))
            .bwFont(.small)
            .foregroundStyle(.bwTextSecondary)
        if onlyTakesBack {
            link("Take my vote back") { send(nil) }
        } else {
            link("Change") {
                isChanging = true
                other = nil
            }
        }
    }

    private var ask: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { head(spread: true) }
                VStack(alignment: .leading, spacing: BWSpace.m) { head(spread: false) }
            }
            choices
                // Offered no more (another scale, other levels): nothing to send.
                .onChange(of: offer.others) { _, others in
                    other = other.flatMap { others.contains($0) ? $0 : nil }
                }
            if let other {
                Button("Vote \(other.label)") { send(other.pick) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true, fullWidth: true))
            }
            if block.mine != nil {
                HStack {
                    link("Take my vote back") { send(nil) }
                    Spacer(minLength: 0)
                    link("Cancel") { isChanging = false }
                }
            }
        }
        .disabled(isBusy)
        .padding(BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.lg))
        .overlay { RoundedRectangle(cornerRadius: BWRadius.lg).strokeBorder(.bwBorder) }
    }

    @ViewBuilder
    private func head(spread: Bool) -> some View {
        Text(GradeVoteWords.question(block))
            .bwFont(.button)
            .foregroundStyle(.bwTextHeading)
        if spread {
            Spacer(minLength: 0)
        }
        if let right = offer.right {
            Button {
                send(right)
            } label: {
                Text("Felt right!")
                    .bwFont(.compactButton)
                    .foregroundStyle(.bwSuccessText)
                    .padding(.horizontal, BWSpace.xl)
                    .frame(minHeight: 36)
                    .background(.bwSuccessBg, in: .capsule)
            }
            .buttonStyle(.plain)
        }
    }

    private var choices: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) { choiceButtons }
            VStack(spacing: BWSpace.m) { choiceButtons }
        }
    }

    @ViewBuilder
    private var choiceButtons: some View {
        if let below = offer.below {
            choice(below)
        }
        BWSelectField(title: offer.otherTitle, value: other?.label ?? "Other", selection: $other) {
            ForEach(offer.others, id: \.self) {
                Text($0.label).tag(GradeVoteChoice?.some($0))
            }
        }
        if let above = offer.above {
            choice(above)
        }
    }

    private func choice(_ choice: GradeVoteChoice) -> some View {
        Button(choice.label) { send(choice.pick) }
            .buttonStyle(BWSecondaryButtonStyle(compact: true, fullWidth: true))
    }

    private func link(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .bwFont(.compactButton)
            .foregroundStyle(.bwAccent)
            .buttonStyle(.plain)
            .frame(minHeight: 36)
            .disabled(isBusy)
    }

    private func send(_ picked: GradeVotePick?) {
        isChanging = false
        other = nil
        pick(picked)
    }
}
