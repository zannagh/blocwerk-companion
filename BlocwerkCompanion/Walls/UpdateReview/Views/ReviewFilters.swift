import SwiftUI

/// The panel pills (when more than one panel got a new photo) and the group pills, each with what is left to check.
struct ReviewFilters: View {
    let model: UpdateReviewModel
    let board: ReviewBoard

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            if board.review.panels.count > 1 {
                row {
                    ReviewFilterChip(title: "All panels", count: "", isSelected: board.panel == nil) { model.show(panel: nil) }
                    ForEach(board.review.panels) { panel in
                        ReviewFilterChip(title: panel.name, count: "\(board.toCheck(on: panel.panelId))", isSelected: board.panel == panel.panelId) {
                            model.show(panel: panel.panelId)
                        }
                    }
                }
            }
            row {
                ForEach(board.groups, id: \.group) { count in
                    ReviewFilterChip(
                        title: ReviewCopy.group(count.group), count: count.toCheck == 0 ? "done" : "\(count.toCheck)",
                        isSelected: count.group == board.group, needsAttention: count.open > 0
                    ) { model.show(group: count.group) }
                }
            }
        }
    }

    private func row(@ViewBuilder _ content: () -> some View) -> some View {
        ScrollView(.horizontal) {
            HStack(spacing: BWSpace.s) { content() }
        }
        .scrollIndicators(.hidden)
    }
}
