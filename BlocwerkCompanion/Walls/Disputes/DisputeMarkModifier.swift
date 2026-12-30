import SwiftUI

extension View {
    /// The dashed bubble of a dispute on this grade label, read as one sentence. Without a mark the label is unchanged.
    /// `overlap`: how far the bubble may reach down onto the label without covering its text.
    func disputeMark(_ mark: GradeMark?, overlap: CGFloat = 5, level: String? = nil) -> some View {
        modifier(DisputeMarkModifier(mark: mark, overlap: overlap, level: level))
    }
}

struct DisputeMarkModifier: ViewModifier {
    let mark: GradeMark?
    let overlap: CGFloat
    /// A gym's level the label shows, read before the sentence.
    var level: String? = nil

    func body(content: Content) -> some View {
        if let mark {
            DisputeBubbleLayout(overlap: overlap) {
                content
                Text(mark.bubble)
                    .bwFont(.chip)
                    .foregroundStyle(.bwAccent)
                    .padding(.horizontal, BWSpace.s)
                    .padding(.vertical, 1)
                    .background(.bwBgSurface, in: .capsule)
                    .overlay { Capsule().strokeBorder(.bwAccent, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2])) }
                    .fixedSize()
                    // Larger still, it would push the boulder's name out of its row.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            }
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(level.map { "Level \($0). \(mark.spoken)" } ?? mark.spoken)
        } else {
            content
        }
    }
}
