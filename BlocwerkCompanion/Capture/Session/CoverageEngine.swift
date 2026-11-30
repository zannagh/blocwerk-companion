import ARKit
import Synchronization

/// Runs the coverage helper on its own queue, away from the frames being recorded. Frames that
/// arrive while one is being looked at are skipped. All work runs on the serial queue.
final class CoverageEngine: Sendable {
    /// The coloured mesh is rebuilt at most this often, in seconds.
    static let overlayInterval: TimeInterval = 1

    private let queue = DispatchQueue(label: "me.zannagh.blocwerk.ios.coverage", qos: .utility)
    private let state = Mutex(CoverageSession())
    private let overlayClock = Mutex(OverlayClock())
    private let isBusy = Mutex(false)
    private let isHoldingMesh = Mutex(false)
    private let onUpdate: @Sendable (CoverageUpdate) -> Void

    init(onUpdate: @escaping @Sendable (CoverageUpdate) -> Void) {
        self.onUpdate = onUpdate
    }

    /// A new capture: no views, a new reference. The mesh stays unless the origin changed.
    func reset(keepingMesh: Bool = true) {
        if !keepingMesh {
            isHoldingMesh.withLock { $0 = false }
        }
        queue.async { [self] in
            let update = state.withLock { session in
                session.reset(keepingMesh: keepingMesh)
                return session.update(hints: [], includeOverlay: true)
            }
            onUpdate(update)
        }
    }

    func setReference(at point: SIMD3<Float>) {
        queue.async { [self] in
            let update = state.withLock { session in
                session.setReference(at: point)
                return session.update(hints: [])
            }
            onUpdate(update)
        }
    }

    func skipStage() {
        queue.async { [self] in
            let update = state.withLock { session in
                session.skipStage()
                return session.update(hints: [], includeOverlay: true)
            }
            onUpdate(update)
        }
    }

    func setCounting(_ isCounting: Bool) {
        queue.async { [self] in
            state.withLock { $0.isCounting = isCounting }
        }
    }

    /// Keeps a mesh from before a pause in the coverage. While `holdingNewMesh`, new ARKit mesh
    /// is not taken in (it is in a provisional origin until relocalisation succeeds).
    func retain(_ mesh: MeshSnapshot?, holdingNewMesh: Bool) {
        isHoldingMesh.withLock { $0 = holdingNewMesh }
        queue.async { [self] in
            state.withLock { session in
                session.retainedMesh = mesh
                if let mesh {
                    session.setMesh(mesh)
                }
            }
        }
    }

    /// Rebuilds the surfels from the current ARKit mesh.
    func submitMesh(_ anchors: MeshAnchors) {
        guard !isHoldingMesh.withLock({ $0 }) else {
            return
        }
        queue.async { [self] in
            let mesh = ARMeshExtractor.snapshot(of: anchors.anchors, worldFrame: 0)
            state.withLock { $0.setMesh(mesh) }
        }
    }

    func submit(_ frame: @autoclosure () -> CoverageFrame) {
        let skip = isBusy.withLock { busy in
            defer { busy = true }
            return busy
        }
        guard !skip else {
            return
        }
        let frame = frame()
        queue.async { [self] in
            let due = overlayClock.withLock { $0.isDue(at: frame.timestamp, interval: Self.overlayInterval) }
            let update = state.withLock { $0.observe(frame, includeOverlay: due) }
            isBusy.withLock { $0 = false }
            onUpdate(update)
        }
    }
}
