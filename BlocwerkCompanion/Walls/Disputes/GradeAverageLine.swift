import SwiftUI

/// The average in the vote bars, what an ascent counts as now: a solid line between the columns, placed from the centre
/// of the column before it.
struct GradeAverageLine: View {
    /// How far towards the next column, 0 to 1.
    let towards: Double
    /// The gap between two columns.
    let spacing: CGFloat

    var body: some View {
        GeometryReader { column in
            Rectangle()
                .fill(.bwTextHeading)
                .frame(width: 3)
                .padding(.horizontal, 2)
                .background(.bwBgSurface)
                .position(x: column.size.width / 2 + towards * (column.size.width + spacing), y: column.size.height / 2)
        }
    }
}
