import SwiftUI

/// The years that have activity, newest first, in a wrapping row above the grid (the web's phone layout).
struct YearSelector: View {
    let years: [Int]
    let selected: Int
    /// The year being read, shown with a spinner.
    var loading: Int?
    let select: (Int) -> Void

    var body: some View {
        FlowRow(spacing: BWSpace.xs) {
            ForEach(years, id: \.self) { year in
                let isSelected = year == selected
                Button { select(year) } label: {
                    HStack(spacing: BWSpace.xs) {
                        Text(String(year))
                        if year == loading {
                            ProgressView().controlSize(.mini)
                        }
                    }
                    .bwFont(.chip)
                    .foregroundStyle(isSelected ? Color.bwOnAccent : .bwTextSecondary)
                    .padding(.vertical, BWSpace.xs)
                    .padding(.horizontal, BWSpace.l)
                    .background(isSelected ? Color.bwAccentFill : .bwInputBg, in: .rect(cornerRadius: BWRadius.sm))
                    .overlay {
                        RoundedRectangle(cornerRadius: BWRadius.sm).strokeBorder(isSelected ? Color.bwAccentFill : .bwBorder)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityValue(year == loading ? "Loading" : "")
            }
        }
    }
}
