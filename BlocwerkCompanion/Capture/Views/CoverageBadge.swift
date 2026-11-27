import SwiftUI

/// The share of the wall that is done, with a bar of all four colours.
struct CoverageBadge: View {
    let summary: CoverageSummary
    let isMock: Bool

    var body: some View {
        VStack(spacing: BWSpace.s) {
            HStack(alignment: .firstTextBaseline, spacing: BWSpace.s) {
                Text(summary.greenFraction, format: .percent.precision(.fractionLength(0)))
                    .bwFont(.pageTitle)
                    .monospacedDigit()
                    .foregroundStyle(.bwTextHeading)
                    .contentTransition(.numericText())
                Text(isMock ? "of what's been seen (mock)" : "of what's been seen")
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            CoverageBar(summary: summary)
                .frame(width: 200, height: 8)
        }
        .padding(.horizontal, BWSpace.xxl)
        .padding(.vertical, BWSpace.l)
        .bwHUDPanel()
        .accessibilityElement(children: .combine)
    }
}
