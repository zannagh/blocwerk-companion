import Synchronization

/// One question for a picture. Either the camera's answer takes it or the guide that waited too long, never both: an
/// answer that comes too late writes nothing.
final class ShotTicket: Sendable {
    private let isTaken = Mutex(false)

    /// - Returns: whether the caller was first.
    func take() -> Bool {
        isTaken.withLock { taken in
            defer { taken = true }
            return !taken
        }
    }
}
