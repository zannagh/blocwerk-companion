import SwiftUI

/// The right-edge swipe forward, in the style of the system's swipe back: from the right edge the page gone back from
/// slides in under the finger; let go past a third of the width (or with a flick) and it is pushed, else it slides
/// out again. Only there while there is a page to go forward to.
struct ForwardSwipe: View {
    let next: WallRoute?
    let go: (WallRoute) -> Void

    /// Where the incoming page's leading edge is while dragging; nil when it is not shown.
    @State private var shift: CGFloat?

    private static let edge: CGFloat = 20

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .trailing) {
                if let next, let shift {
                    WallRouteScreen(route: next)
                        .frame(width: width, height: proxy.size.height)
                        .background(.bwBg)
                        .shadow(color: .black.opacity(0.2), radius: 10)
                        .offset(x: shift)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                if let next {
                    Color.clear
                        .frame(width: Self.edge)
                        .contentShape(.rect)
                        .gesture(drag(width: width, to: next))
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        }
    }

    private func drag(width: CGFloat, to next: WallRoute) -> some Gesture {
        DragGesture(minimumDistance: 8, coordinateSpace: .global)
            .onChanged { value in shift = Self.shift(width: width, translation: value.translation.width) }
            .onEnded { value in
                if Self.commits(width: width, predicted: value.predictedEndTranslation.width) {
                    withAnimation(.easeOut(duration: 0.2)) { shift = 0 } completion: {
                        var still = Transaction()
                        still.disablesAnimations = true
                        withTransaction(still) { go(next) }
                        shift = nil
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.2)) { shift = width } completion: { shift = nil }
                }
            }
    }

    /// The incoming page's leading edge for a drag `translation` points to the right (negative: leftwards).
    static func shift(width: CGFloat, translation: CGFloat) -> CGFloat {
        min(max(width + translation, 0), width)
    }

    /// Whether letting go pushes the page: dragged (or flicked) over a third of the width to the left.
    static func commits(width: CGFloat, predicted: CGFloat) -> Bool {
        -predicted > width / 3
    }
}
