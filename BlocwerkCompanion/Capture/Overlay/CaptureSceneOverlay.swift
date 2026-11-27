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

    private func rebuildCoverage(_ patches: [ColoredPatch], wallRight: SIMD3<Float>) {
        coverageEntity.children.removeAll()
        for status in CoverageStatus.allCases {
            let group = patches.filter { $0.status == status }.map(\.patch)
            guard let descriptor = PatchMeshBuilder.descriptor(for: group, wallRight: wallRight),
                  let mesh = try? MeshResource.generate(from: [descriptor])
            else {
                continue
            }
            var material = UnlitMaterial(color: status.uiColor)
            material.blending = .transparent(opacity: .init(floatLiteral: 0.5))
            material.faceCulling = .none
            coverageEntity.addChild(ModelEntity(mesh: mesh, materials: [material]))
        }
    }
}
