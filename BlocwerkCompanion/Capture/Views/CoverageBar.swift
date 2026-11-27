import SwiftUI

/// Area per colour, green first.
struct CoverageBar: View {
    let summary: CoverageSummary

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 0) {
                ForEach(CoverageStatus.allCases.reversed(), id: \.self) { status in
                    status.color
                        .frame(width: geometry.size.width * share(of: status))
                }
            }
            .clipShape(.capsule)
            .background(Color.secondary.opacity(0.3), in: .capsule)
        }
    }

    private func share(of status: CoverageStatus) -> CGFloat {
        let total = summary.totalArea
        return total > 0 ? CGFloat((summary.area[status] ?? 0) / total) : 0
    }
}
