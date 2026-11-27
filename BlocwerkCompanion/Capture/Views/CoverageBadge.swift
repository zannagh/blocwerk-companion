import SwiftUI

/// The share of the wall that is done, with a bar of all four colours.
struct CoverageBadge: View {
    let summary: CoverageSummary
    let isMock: Bool

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(summary.greenFraction, format: .percent.precision(.fractionLength(0)))
                    .font(.title.weight(.bold).monospacedDigit())
                    .contentTransition(.numericText())
                Text(isMock ? "covered (mock)" : "covered")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            CoverageBar(summary: summary)
                .frame(width: 200, height: 8)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}
