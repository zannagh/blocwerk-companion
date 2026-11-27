import RealityKit
import UIKit

/// The mesh coloured by coverage and a quiet marker for the reference direction, drawn into a
/// RealityKit scene. Used over the camera on the phone and over the synthetic wall in the mock.
@MainActor
final class CaptureSceneOverlay {
    let root = AnchorEntity(world: .zero)

    private let coverageEntity = Entity()
    private let referenceEntity = Entity()
    private var shownReference: ReferencePlane?
    private var shownVersion = -1

    init() {
        root.addChild(coverageEntity)
        root.addChild(referenceEntity)
    }

    /// - Parameter version: rises when `overlay` changed; an unchanged version is not redrawn.
    func update(reference: ReferencePlane?, overlay: [OverlayGeometry], version: Int, showsCoverage: Bool) {
        if reference != shownReference {
            shownReference = reference
            showReference(reference)
        }
        coverageEntity.isEnabled = showsCoverage
        guard showsCoverage, version != shownVersion else {
            return
        }
        shownVersion = version
        show(overlay)
    }

    private func show(_ groups: [OverlayGeometry]) {
        coverageEntity.children.removeAll()
        for group in groups {
            guard let mesh = try? MeshResource.generate(from: [PatchMeshBuilder.descriptor(for: group)]) else {
                continue
            }
            var material = UnlitMaterial(color: group.status.uiColor)
            material.blending = .transparent(opacity: .init(floatLiteral: 0.55))
            material.faceCulling = .none
            coverageEntity.addChild(ModelEntity(mesh: mesh, materials: [material]))
        }
    }

    /// A thin translucent disc on the reference surface, facing out of it.
    private func showReference(_ reference: ReferencePlane?) {
        referenceEntity.children.removeAll()
        guard let reference else {
            return
        }
        var material = UnlitMaterial(color: .white)
        material.blending = .transparent(opacity: .init(floatLiteral: 0.45))
        let disc = ModelEntity(mesh: .generateCylinder(height: 0.004, radius: 0.12), materials: [material])
        disc.position = reference.origin + reference.direction * 0.02
        disc.orientation = simd_quatf(from: SIMD3<Float>(0, 1, 0), to: reference.direction)
        referenceEntity.addChild(disc)
    }
}
