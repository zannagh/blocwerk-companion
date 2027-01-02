import MetalKit
import SwiftUI

/// Draws the stage and turns the fingers' moves into the camera's.
@MainActor
final class ProductModelStageCoordinator: NSObject, MTKViewDelegate {
    let renderer: ProductModelRenderer
    var orbit: Binding<ProductModelOrbit>

    init(renderer: ProductModelRenderer, orbit: Binding<ProductModelOrbit>) {
        self.renderer = renderer
        self.orbit = orbit
    }

    func addGestures(to view: MTKView) {
        let pan = UIPanGestureRecognizer(target: self, action: #selector(panned))
        // Two fingers only zoom.
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(UIPinchGestureRecognizer(target: self, action: #selector(pinched)))
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        view.setNeedsDisplay()
    }

    func draw(in view: MTKView) {
        guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let commands = renderer.queue.makeCommandBuffer()
        else {
            return
        }
        renderer.encode(into: pass, size: view.drawableSize, orbit: orbit.wrappedValue, commands: commands)
        commands.present(drawable)
        commands.commit()
    }

    /// A drag across the whole height is a full turn.
    @objc private func panned(_ gesture: UIPanGestureRecognizer) {
        guard let view = gesture.view, view.bounds.height > 0 else {
            return
        }
        let moved = gesture.translation(in: view)
        gesture.setTranslation(.zero, in: view)
        let turn = 2 * Float.pi / Float(view.bounds.height)
        orbit.wrappedValue.turn(across: -Float(moved.x) * turn, down: -Float(moved.y) * turn)
    }

    @objc private func pinched(_ gesture: UIPinchGestureRecognizer) {
        orbit.wrappedValue.zoom(by: Float(gesture.scale))
        gesture.scale = 1
    }
}
