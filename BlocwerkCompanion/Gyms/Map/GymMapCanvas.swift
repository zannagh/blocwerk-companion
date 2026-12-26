import SwiftUI

/// The floor on a canvas. It is animatable, so a move the app makes is drawn on its way.
struct GymMapCanvas: View, @preconcurrency Animatable {
    let picture: GymMapPicture
    var viewport: GymMapViewport
    /// Where a move ends.
    let target: GymMapViewport
    let isHeld: Bool
    let memo: GymMapWordMemo

    var animatableData: AnimatablePair<CGFloat, AnimatablePair<CGFloat, CGFloat>> {
        get { AnimatablePair(viewport.scale, AnimatablePair(viewport.x, viewport.y)) }
        set { viewport = GymMapViewport(scale: newValue.first, x: newValue.second.first, y: newValue.second.second) }
    }

    var body: some View {
        Canvas { context, size in
            GymMapPainter(picture: picture, viewport: viewport, size: size)
                .draw(in: context, isMoving: isHeld || viewport != target, memo: memo)
        }
    }
}
