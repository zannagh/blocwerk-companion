import RealityKit
import UIKit

/// The mesh coloured by coverage and a quiet marker for the reference direction, drawn into a
/// RealityKit scene. Used over the camera on the phone and over the mock scene. The mesh comes
/// in chunks; only chunks whose fingerprint changed are rebuilt, and their meshes are made off
/// the main thread.
@MainActor
final class CaptureSceneOverlay {
    let root = AnchorEntity(world: .zero)

    private let coverageEntity = Entity()
    private let referenceEntity = Entity()
    private var shownReference: ReferencePlane?
    private var shownVersion = -1
    private var chunks: [SIMD3<Int32>: (fingerprint: Int, entity: Entity)] = [:]

    init() {
        root.addChild(coverageEntity)
        root.addChild(referenceEntity)
    }

    /// - Parameter version: rises when `overlay` changed; an unchanged version is not looked at.
    func update(reference: ReferencePlane?, overlay: [OverlayChunk], version: Int, showsCoverage: Bool) {
        if reference != shownReference {
            shownReference = reference
            referenceEntity.children.removeAll()
            if let reference {
                referenceEntity.addChild(ReferenceMarker.entity(for: reference))
            }
        }
        coverageEntity.isEnabled = showsCoverage
        guard showsCoverage, version != shownVersion else {
            return
        }
        shownVersion = version
        apply(overlay)
    }

    private func apply(_ overlay: [OverlayChunk]) {
        let wanted = Set(overlay.map(\.id))
        for (id, chunk) in chunks where !wanted.contains(id) {
            chunk.entity.removeFromParent()
            chunks[id] = nil
        }
        for chunk in overlay where chunks[chunk.id]?.fingerprint != chunk.fingerprint {
            let entity = chunks[chunk.id]?.entity ?? Entity()
            if chunks[chunk.id] == nil {
                coverageEntity.addChild(entity)
            }
            chunks[chunk.id] = (chunk.fingerprint, entity)
            let fingerprint = chunk.fingerprint
            let groups = chunk.groups
            Task { [weak self] in
                let models = await Self.models(groups)
                guard let self, self.chunks[chunk.id]?.fingerprint == fingerprint else {
                    return
                }
                entity.children.removeAll()
                for (mesh, status) in models {
                    entity.addChild(ModelEntity(mesh: mesh, materials: [Self.material(status)]))
                }
            }
        }
    }

    /// Builds the meshes away from the main actor.
    nonisolated private static func models(_ groups: [OverlayGeometry]) async -> [(MeshResource, CoverageStatus)] {
        var models: [(MeshResource, CoverageStatus)] = []
        for group in groups {
            if let mesh = try? await MeshResource(from: [PatchMeshBuilder.descriptor(for: group)]) {
                models.append((mesh, group.status))
            }
        }
        return models
    }

    private static func material(_ status: CoverageStatus) -> UnlitMaterial {
        var material = UnlitMaterial(color: status.uiColor)
        material.blending = .transparent(opacity: .init(floatLiteral: 0.55))
        material.faceCulling = .none
        return material
    }
}
