import RealityKit
import UIKit

/// The wall box outline and the coloured coverage patches, drawn into a RealityKit scene. Used
/// over the camera on the phone and over the synthetic wall in the mock scan.
@MainActor
final class CaptureSceneOverlay {
    let root = AnchorEntity(world: .zero)

    private let boxEntity = Entity()
    private let coverageEntity = Entity()
    private var shownBox: WallBox?
    private var shownVersion = -1
    private var shownPatchCount = -1
    private var generation = 0

    init() {
        root.addChild(boxEntity)
        root.addChild(coverageEntity)
    }

    func update(box: WallBox?, coverage: CoverageDisplay, showsCoverage: Bool) {
        if box != shownBox {
            shownBox = box
            rebuildBox(box)
        }
        coverageEntity.isEnabled = showsCoverage
        let patchCount = coverage.patches.count
        guard showsCoverage, let box,
              coverage.version != shownVersion || patchCount != shownPatchCount
        else {
            return
        }
        shownVersion = coverage.version
        shownPatchCount = patchCount
        rebuildCoverage(coverage.patches, wallRight: box.right)
    }

    private func rebuildBox(_ box: WallBox?) {
        boxEntity.children.removeAll()
        guard let box else {
            return
        }
        let corners = box.faceCorners
        let material = UnlitMaterial(color: .white)
        for index in corners.indices {
            let edge = WallBoxEdge.entity(
                from: corners[index], to: corners[(index + 1) % corners.count], material: material)
            boxEntity.addChild(edge)
        }
        for corner in [box.floorStart, box.floorEnd] {
            let marker = ModelEntity(mesh: .generateSphere(radius: 0.03), materials: [material])
            marker.position = corner
            boxEntity.addChild(marker)
        }
    }

    /// The vertices are worked out off the main thread; a newer update wins over an older one.
    private func rebuildCoverage(_ patches: [ColoredPatch], wallRight: SIMD3<Float>) {
        generation += 1
        let current = generation
        Task { [weak self] in
            let groups = await Self.geometry(patches, wallRight: wallRight)
            guard let self, current == self.generation else {
                return
            }
            self.show(groups)
        }
    }

    @concurrent
    private static func geometry(_ patches: [ColoredPatch], wallRight: SIMD3<Float>) async -> [PatchGeometry] {
        PatchGeometry.make(from: patches, wallRight: wallRight)
    }

    private func show(_ groups: [PatchGeometry]) {
        coverageEntity.children.removeAll()
        for group in groups {
            guard let mesh = try? MeshResource.generate(from: [PatchMeshBuilder.descriptor(for: group)]) else {
                continue
            }
            var material = UnlitMaterial(color: group.status.uiColor)
            material.blending = .transparent(opacity: .init(floatLiteral: 0.6))
            material.faceCulling = .none
            coverageEntity.addChild(ModelEntity(mesh: mesh, materials: [material]))
        }
    }
}
