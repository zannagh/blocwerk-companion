import Synchronization

/// A completion handler that runs at most once, whichever of its callers comes first.
final class HealthOnceCall: Sendable {
    private let handler: Mutex<(@Sendable () -> Void)?>

    init(_ handler: @escaping @Sendable () -> Void) {
        self.handler = Mutex(handler)
    }

    func call() {
        let pending = handler.withLock { stored in
            defer { stored = nil }
            return stored
        }
        pending?()
    }
}
