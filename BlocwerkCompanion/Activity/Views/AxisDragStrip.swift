import SwiftUI

/// A narrow strip over a chart's y axis: every 28 points dragged is one step, down +1 and up -1.
struct AxisDragStrip: View {
    let onStep: (Int) -> Void

    @State private var applied = 0

    var body: some View {
        Rectangle().fill(.clear)
            .frame(width: 36)
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 4)
                    .onChanged { drag in
                        let steps = Int((drag.translation.height / 28).rounded(.towardZero))
                        if steps != applied {
                            onStep(steps > applied ? 1 : -1)
                            applied = steps
                        }
                    }
                    .onEnded { _ in applied = 0 })
            .accessibilityLabel("Zoom the grade axis")
            .accessibilityAdjustableAction { direction in
                onStep(direction == .increment ? -1 : 1)
            }
    }
}
