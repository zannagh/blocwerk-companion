import SwiftUI

/// The years that have activity, newest first, down the left of the grid.
struct YearSelector: View {
    let years: [Int]
    let selected: Int
    let select: (Int) -> Void

    var body: some View {
        VStack(spacing: BWSpace.xs) {
            ForEach(years, id: \.self) { year in
                let isSelected = year == selected
                Button { select(year) } label: {
                    Text(String(year))
                        .bwFont(.chip)
                        .foregroundStyle(isSelected ? Color.bwOnAccent : .bwTextSecondary)
                        .padding(.vertical, BWSpace.xs)
                        .padding(.horizontal, BWSpace.l)
                        .background(isSelected ? Color.bwAccent : .bwInputBg, in: .rect(cornerRadius: BWRadius.sm))
                        .overlay {
                            RoundedRectangle(cornerRadius: BWRadius.sm).strokeBorder(isSelected ? Color.bwAccent : .bwBorder)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}
