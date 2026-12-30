import SwiftUI

/// "counts as 6C" above the average's line. Every column has the row, so that the bars stay level.
struct GradeAverageCaption: View {
    /// Nil in the columns beside the line's.
    let label: String?
    let towards: Double
    let spacing: CGFloat

    var body: some View {
        Text(" ")
            .bwFont(.chip)
            .frame(maxWidth: .infinity)
            .overlay {
                if let label {
                    GeometryReader { column in
                        Text("counts as \(label)")
                            .bwFont(.chip)
                            .foregroundStyle(.bwTextHeading)
                            .fixedSize()
                            // Larger still, it would run over the card's edge.
                            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                            .position(
                                x: column.size.width / 2 + towards * (column.size.width + spacing), y: column.size.height / 2)
                    }
                }
            }
    }
}
