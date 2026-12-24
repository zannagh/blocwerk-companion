import SwiftUI

/// A grade label with a bubble on its top right corner. The room the bubble needs is part of the size, so it is never
/// cut off and lies on nothing beside the label; the same room below keeps the label where it was.
struct DisputeBubbleLayout: Layout {
    /// How far the bubble reaches down onto the label, and out past its right edge.
    var overlap: CGFloat = 5
    private let hang: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let (label, bubble) = (subviews[0].sizeThatFits(.unspecified), subviews[1].sizeThatFits(.unspecified))
        return CGSize(
            width: max(label.width + hang, bubble.width), height: label.height + 2 * max(bubble.height - overlap, 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: CGPoint(x: bounds.maxX - hang, y: bounds.midY), anchor: .trailing, proposal: .unspecified)
        subviews[1].place(at: CGPoint(x: bounds.maxX, y: bounds.minY), anchor: .topTrailing, proposal: .unspecified)
    }
}
