import SwiftUI

/// One line of the card's boulder list.
struct HoldBoulderLine: View {
    let use: HoldUse
    let opens: Bool

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(spacing: BWSpace.m) {
            Circle().fill(HoldPalette.rgb(BoulderHoldColors.stroke(use.kind))).frame(width: 8, height: 8)
            // At the large text sizes the name has a line of its own, else it is squeezed.
            if textSize >= .xxLarge {
                VStack(alignment: .leading, spacing: BWSpace.xxs) {
                    name
                    HStack(spacing: BWSpace.m) { facts }
                }
            } else {
                name
                facts
            }
            Spacer(minLength: 0)
            if opens {
                Image(systemName: "chevron.forward").bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
        .frame(minHeight: 44)
        .contentShape(.rect)
    }

    private var name: some View {
        Text(use.name).bwFont(.body).foregroundStyle(.bwText).multilineTextAlignment(.leading)
    }

    @ViewBuilder
    private var facts: some View {
        if let grade = use.grade, !grade.isEmpty {
            Text(grade).bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        if use.isDraft {
            BWBadge(text: "draft", kind: .info)
        }
        if use.isHistoric {
            BWBadge(text: "historic")
        }
    }
}
