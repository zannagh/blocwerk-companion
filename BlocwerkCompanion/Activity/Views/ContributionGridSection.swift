import SwiftUI

/// The year grid with its year selector, month labels and legend. A day is a button that opens its card.
struct ContributionGridSection: View {
    let model: ActivityViewModel

    @Environment(\.dynamicTypeSize) private var textSize

    /// From one week's squares to the next.
    static let step: CGFloat = 14

    private let gap: CGFloat = 3
    private var cell: CGFloat { Self.step - gap }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xxs) {
            if model.years.count > 1 {
                YearSelector(years: model.years, selected: model.selectedYear, loading: model.loadingYear) { year in Task { await model.select(year: year) } }
                    .padding(.bottom, BWSpace.s)
            }
            if let grid = model.yearGrid {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        gridBody(grid)
                    }
                    .onAppear { proxy.scrollTo(grid.columns.count - 1, anchor: .trailing) }
                    .onChange(of: grid.year) { proxy.scrollTo(grid.columns.count - 1, anchor: .trailing) }
                }
            }
            GridLegend()
        }
    }

    private func gridBody(_ grid: ContributionGrid) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            HStack(spacing: gap) {
                ForEach(grid.columns.indices, id: \.self) { week in
                    VStack(spacing: gap) {
                        ForEach(grid.columns[week], id: \.date) { day in
                            Button { Task { await model.select(day: day.date) } } label: {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.bwIntensity(day.intensity))
                                    .frame(width: cell, height: cell)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(ActivityFormat.formatted(day.date.date, "MMM d", in: .gmt)) — \(ActivityFormat.intensity(day.intensity))")
                        }
                    }
                    .id(week)
                }
            }
            monthLabels(grid)
        }
    }

    /// As high as the text is.
    private func monthLabels(_ grid: ContributionGrid) -> some View {
        let step = Self.step
        return ZStack(alignment: .topLeading) {
            ForEach(grid.monthLabels(at: textSize), id: \.self) { label in
                Text(label.name)
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
                    .fixedSize()
                    .offset(x: CGFloat(label.column) * step)
            }
        }
        .frame(width: CGFloat(grid.columns.count) * step, alignment: .topLeading)
        .frame(minHeight: 18, alignment: .top)
        .accessibilityHidden(true)
    }
}
