import RealityKit
import UIKit

/// A thin translucent disc on the reference surface, facing out of it.
enum ReferenceMarker {
    @MainActor
    static func entity(for reference: ReferencePlane) -> Entity {
        var material = UnlitMaterial(color: .white)
        material.blending = .transparent(opacity: .init(floatLiteral: 0.45))
        let disc = ModelEntity(mesh: .generateCylinder(height: 0.004, radius: 0.12), materials: [material])
        disc.position = reference.origin + reference.direction * 0.02
        disc.orientation = simd_quatf(from: SIMD3<Float>(0, 1, 0), to: reference.direction)
        return disc
    }
}
