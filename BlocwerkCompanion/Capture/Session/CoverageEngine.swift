import ARKit
import Synchronization

/// Runs the coverage helper on its own queue, away from the frames being recorded. Frames that
/// arrive while one is being looked at are skipped.
final class CoverageEngine: Sendable {
    private let queue = DispatchQueue(label: "me.zannagh.blocwerk.ios.coverage", qos: .utility)
    private let state = Mutex(CoverageSession())
    private let isBusy = Mutex(false)
    private let onUpdate: @Sendable (CoverageUpdate) -> Void

    init(onUpdate: @escaping @Sendable (CoverageUpdate) -> Void) {
        self.onUpdate = onUpdate
    }

    func setBox(_ box: WallBox?) {
        queue.async { [self] in
            let update = state.withLock { session in
                session.setBox(box)
                return session.update(hints: [])
            }
            onUpdate(update)
        }
    }

    func setCounting(_ isCounting: Bool) {
        queue.async { [self] in
            state.withLock { $0.isCounting = isCounting }
        }
    }

    /// Rebuilds the patches from the current ARKit mesh.
    func submitMesh(_ anchors: MeshAnchors) {
        queue.async { [self] in
            guard state.withLock({ $0.map != nil }) else {
                return
            }
            let mesh = ARMeshExtractor.snapshot(of: anchors.anchors, worldFrame: 0)
            let samples = MeshSurface.samples(of: mesh)
            state.withLock { $0.setSurface(samples) }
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
            let update = state.withLock { $0.observe(frame) }
            isBusy.withLock { $0 = false }
            onUpdate(update)
        }
    }
}
