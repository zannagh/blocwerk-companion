import Foundation

/// The revise's "Hold to see original": the boulder as it was set, read once, to look at while picking on today's wall.
extension BoulderEditorModel {
    /// Reads the boulder's older state on a revise. Without one (nothing older, an instance without the routes,
    /// offline) there is no button.
    func loadReference(from service: (any GenerationReadService)?) async {
        guard case .revise(let boulderId) = mode, let service, reference == nil,
              let then = try? await service.then(wallId, boulderId: boulderId), let generation = then.generation,
              let panels = try? await service.panels(wallId, generation: generation).panels
        else {
            return
        }
        reference = BoulderOriginal(then: then, panels: panels)
    }
}
