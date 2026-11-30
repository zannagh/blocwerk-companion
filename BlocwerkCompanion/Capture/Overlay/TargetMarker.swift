import RealityKit
import UIKit

/// Marks the part of the wall the hint points at: a bright ring lying on the wall, about as
/// large as the weak area, with a short stem out of it so it shows from the side too.
enum TargetMarker {
    @MainActor
    static func entity(for target: HintTarget) -> Entity {
        var material = UnlitMaterial(color: UIColor(red: 1, green: 0.78, blue: 0.2, alpha: 1))
        material.blending = .transparent(opacity: .init(floatLiteral: 0.9))
        let radius = min(max(sqrt(target.area / .pi), 0.15), 0.6)
        let root = Entity()
        root.position = target.centre + target.normal * 0.03
        root.orientation = simd_quatf(from: SIMD3<Float>(0, 1, 0), to: target.normal)
        for step in 0..<24 {
            let angle = Float(step) / 24 * 2 * .pi
            let dot = ModelEntity(mesh: .generateSphere(radius: 0.02), materials: [material])
            dot.position = [cos(angle) * radius, 0, sin(angle) * radius]
            root.addChild(dot)
        }
        let stem = ModelEntity(mesh: .generateCylinder(height: 0.25, radius: 0.01), materials: [material])
        stem.position = [0, 0.125, 0]
        root.addChild(stem)
        return root
    }
}
