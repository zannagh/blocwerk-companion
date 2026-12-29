import SwiftUI

/// One line of the card's boulder list.
struct HoldBoulderLine: View {
    let use: HoldUse
    let opens: Bool

    var body: some View {
        HStack(spacing: BWSpace.m) {
            Circle().fill(HoldPalette.rgb(BoulderHoldColors.stroke(use.kind))).frame(width: 8, height: 8)
            Text(use.name).bwFont(.body).foregroundStyle(.bwText).multilineTextAlignment(.leading)
            if let grade = use.grade, !grade.isEmpty {
                Text(grade).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if use.isDraft {
                flag("draft")
            }
            if use.isHistoric {
                flag("historic")
            }
            Spacer(minLength: 0)
            if opens {
                Image(systemName: "chevron.forward").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
        .frame(minHeight: 44)
        .contentShape(.rect)
    }

    private func flag(_ word: String) -> some View {
        Text(word).bwFont(.small).foregroundStyle(.bwTextSecondary)
            .padding(.horizontal, BWSpace.xs)
            .overlay(RoundedRectangle(cornerRadius: BWSpace.xs).stroke(.bwTextSecondary.opacity(0.4)))
    }
}
