import RealityKit
import UIKit

/// Marks the surface taken as the wall's direction: a translucent disc on it and a short arrow
/// out of it, large enough to see when the wrong surface was picked.
enum ReferenceMarker {
    @MainActor
    static func entity(for reference: ReferencePlane) -> Entity {
        var material = UnlitMaterial(color: .white)
        material.blending = .transparent(opacity: .init(floatLiteral: 0.6))
        let root = Entity()
        root.position = reference.origin + reference.direction * 0.02
        root.orientation = simd_quatf(from: SIMD3<Float>(0, 1, 0), to: reference.direction)
        root.addChild(ModelEntity(mesh: .generateCylinder(height: 0.006, radius: 0.25), materials: [material]))
        let arrow = ModelEntity(mesh: .generateCylinder(height: 0.4, radius: 0.015), materials: [material])
        arrow.position = [0, 0.2, 0]
        root.addChild(arrow)
        let tip = ModelEntity(mesh: .generateCone(height: 0.1, radius: 0.04), materials: [material])
        tip.position = [0, 0.45, 0]
        root.addChild(tip)
        return root
    }
}
