import Synchronization

/// Collects what the pipeline reports about depth.
final class DepthResults: Sendable {
    private let values = Mutex<[Bool]>([])

    var all: [Bool] {
        values.withLock { $0 }
    }

    func add(_ written: Bool) {
        values.withLock { $0.append(written) }
    }
}
