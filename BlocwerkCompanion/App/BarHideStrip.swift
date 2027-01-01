import SwiftUI

/// The chevron strip on top of the bottom bar. It folds the bar on a tap or a drag downwards; a sideways drag folds
/// nothing, and one in from the left edge goes back, as it does on the page above.
struct BarHideStrip: View {
    let collapse: () -> Void

    var body: some View {
        Button(action: collapse) {
            Image(systemName: "chevron.down")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.bwTextSecondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // Ahead of the button: a finger that has moved is no tap any more.
        .highPriorityGesture(DragGesture(minimumDistance: 10, coordinateSpace: .global).onEnded(dragged))
        .accessibilityLabel("Hide navigation bar")
    }

    private func dragged(_ drag: DragGesture.Value) {
        switch BarStripDrag.meaning(startX: drag.startLocation.x, translation: drag.translation) {
        case .fold: collapse()
        case .back: SwipeBackDelegate.goBack()
        case .nothing: break
        }
    }
}
