import SwiftUI

/// Gives the swipe-to-delete rows inside a scrolling list one `SwipeRowGroup`: opening one closes the others, and the
/// list scrolling or a tap anywhere in it closes the open one.
struct SwipeRowGroupModifier: ViewModifier {
    @State private var group = SwipeRowGroup()

    func body(content: Content) -> some View {
        content
            .environment(\.swipeRowGroup, group)
            .onScrollPhaseChange { _, phase in
                if phase != .idle {
                    group.closeAll()
                }
            }
            .simultaneousGesture(TapGesture().onEnded {
                if group.openRow != nil {
                    group.closeAll()
                }
            })
    }
}

extension EnvironmentValues {
    /// The list's swipe-to-delete rows; nil outside a `swipeRowGroup()`, where a row keeps to itself.
    @Entry var swipeRowGroup: SwipeRowGroup?
}

extension View {
    /// Put on the scrolling list (a `BWPage`) whose rows use `swipeToDelete`.
    func swipeRowGroup() -> some View {
        modifier(SwipeRowGroupModifier())
    }
}
