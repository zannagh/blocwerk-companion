import Foundation

/// The ARKit mesh of one package across pauses, kept per anchor identifier so nothing is saved
/// twice. A resume from the background makes ARKit start its mesh over; the anchors from before
/// that are kept, and at the end the current anchors replace any with the same identifier.
struct MeshArchive: Sendable {
    /// The anchors when the last segment paused.
    private(set) var paused: [UUID: MeshSnapshot] = [:]
    /// The anchors from before every resume that rebuilt the mesh.
    private(set) var beforeResume: [UUID: MeshSnapshot] = [:]

    mutating func pause(with current: [UUID: MeshSnapshot]) {
        paused = current
    }

    /// The session was restarted: what was meshed at the pause is kept as it was.
    mutating func resumeRebuildsMesh() {
        beforeResume.merge(paused) { _, newer in newer }
    }

    /// The mesh from before the restart, for coverage while ARKit has not meshed it again.
    var retained: MeshSnapshot? {
        beforeResume.isEmpty ? nil : Self.combined(beforeResume)
    }

    /// The package's mesh. Without the origin, only what was meshed before losing it fits.
    func final(current: [UUID: MeshSnapshot], keepsOrigin: Bool) -> MeshSnapshot {
        var parts = beforeResume
        parts.merge(keepsOrigin ? current : paused) { _, newer in newer }
        return Self.combined(parts)
    }

    private static func combined(_ parts: [UUID: MeshSnapshot]) -> MeshSnapshot {
        parts.sorted { $0.key.uuidString < $1.key.uuidString }
            .reduce(MeshSnapshot()) { $0.merged(with: $1.value) }
    }
}
