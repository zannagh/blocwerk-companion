import MetalKit
import SwiftUI

/// The shape on screen: one finger turns it, two come closer, as in the website's viewer.
struct ProductModelStage: UIViewRepresentable {
    let renderer: ProductModelRenderer
    @Binding var orbit: ProductModelOrbit

    func makeCoordinator() -> ProductModelStageCoordinator {
        ProductModelStageCoordinator(renderer: renderer, orbit: $orbit)
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: context.coordinator.renderer.device)
        view.colorPixelFormat = ProductModelRenderer.colorFormat
        view.depthStencilPixelFormat = ProductModelRenderer.depthFormat
        view.sampleCount = ProductModelRenderer.samples
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.isOpaque = false
        view.backgroundColor = .clear
        // Drawn only when something changed.
        view.isPaused = true
        view.enableSetNeedsDisplay = true
        view.delegate = context.coordinator
        context.coordinator.addGestures(to: view)
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.orbit = $orbit
        // Read here, so that a turn by button draws again.
        _ = orbit
        view.setNeedsDisplay()
    }
}
