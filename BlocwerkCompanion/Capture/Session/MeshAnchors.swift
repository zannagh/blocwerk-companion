import ARKit

/// Carries mesh anchors to the coverage queue.
///
/// `@unchecked Sendable`: ARKit hands out a new anchor object for every mesh update and does not
/// change one it delivered; the app only reads them.
struct MeshAnchors: @unchecked Sendable {
    let anchors: [ARMeshAnchor]

    init(_ anchors: [ARAnchor]) {
        self.anchors = anchors.compactMap { $0 as? ARMeshAnchor }
    }
}
