import SwiftUI

/// A row that slides left under the finger to show a red bin, as the system's swipe actions do. Tapping the bin
/// deletes (after `confirmation`, when there is one); tapping the row, sliding it back, scrolling the list or opening
/// another row closes it. The row is one accessibility element with the delete as a named action. Works in a scroll
/// view or a page, where the system's `.swipeActions` (List only) does not.
struct SwipeToDeleteRow<Content: View>: View {
    let label: String
    let confirmation: String?
    let delete: () -> Void
    @ViewBuilder let content: Content

    @Environment(\.swipeRowGroup) private var group
    @State private var id = UUID()
    @State private var state = SwipeRowState()
    @State private var asks = false
    @ScaledMetric(relativeTo: .body) private var reveal = SwipeRowMath.reveal

    var body: some View {
        content
            .accessibilityElement(children: .combine)
            .accessibilityAction(named: label) { requestDelete() }
            .overlay {
                // While a bin shows, a tap on a row closes it rather than opening the row.
                if state.isOpen || group?.openRow != nil {
                    Color.clear.contentShape(.rect).onTapGesture { closeAll() }.accessibilityHidden(true)
                }
            }
            .offset(x: state.offset)
            .background(alignment: .trailing) { SwipeRowBin(width: reveal, isShown: state.offset < 0, tap: requestDelete) }
            .gesture(SwipeRowPan(
                isOpen: state.isOpen,
                changed: { state.reveal = reveal; state.changed($0) },
                ended: { translation, velocity in update { $0.ended(translation, velocity: velocity) } },
                cancelled: { update { $0.cancelled() } }))
            .onChange(of: group?.openRow) { _, open in
                if open != id, state.isOpen {
                    update { $0.settle(open: false) }
                }
            }
            .onChange(of: reveal) {
                // A new text size: the bin is wider or narrower, and an open row moves with it.
                update { row in
                    let open = row.isOpen
                    row.settle(open: open)
                }
            }
            .onDisappear { group?.closed(id) }
            .confirmationDialog(confirmation ?? label, isPresented: $asks, titleVisibility: .visible) {
                Button(label, role: .destructive) { delete() }
            }
            .onChange(of: asks) { _, now in
                // Deleted or cancelled: the row closes and the list forgets it was open.
                if !now {
                    update { $0.settle(open: false) }
                }
            }
    }

    private func requestDelete() {
        if confirmation == nil {
            update { $0.settle(open: false) }
            delete()
        } else {
            asks = true
        }
    }

    private func closeAll() {
        update { $0.settle(open: false) }
        group?.closeAll()
    }

    /// Changes the state with the settling animation and tells the group which row, if any, shows its bin.
    private func update(_ change: (inout SwipeRowState) -> Void) {
        withAnimation(.snappy(duration: 0.25)) {
            state.reveal = reveal
            change(&state)
        }
        if state.isOpen {
            group?.opened(id)
        } else {
            group?.closed(id)
        }
    }
}
