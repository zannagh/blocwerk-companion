import SwiftUI

/// What a row of "Your climbs here" says: the grade, how it went, and when; the time goes below when it does not fit
/// beside them (large text), so it is never broken in the middle.
struct ClimbRowFacts: View {
    let grade: String
    let type: AscentType
    let at: Date
    var isWaiting = false

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.m) {
                result
                Spacer(minLength: 0)
                time
            }
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                HStack(spacing: BWSpace.m) { result }
                time
            }
            .padding(.vertical, BWSpace.s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var result: some View {
        Text(grade).bwFont(.itemName).foregroundStyle(.bwTextHeading)
        ResultBadge(result: type.rawValue)
    }

    private var time: some View {
        HStack(spacing: BWSpace.m) {
            if isWaiting {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .foregroundStyle(.bwTextSecondary)
                    .accessibilityLabel("Waiting to sync")
            }
            Text(ActivityFormat.formatted(at, "EEE, d MMM, HH:mm"))
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
        }
    }
}
