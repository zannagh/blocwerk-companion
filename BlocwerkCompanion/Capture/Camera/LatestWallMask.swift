import Synchronization

/// The wall's place in the image from the latest coverage update, handed from the coverage
/// queue to the frames queue for metering.
final class LatestWallMask: Sendable {
    private let value = Mutex<WallMask?>(nil)

    func set(_ mask: WallMask?) {
        value.withLock { $0 = mask }
    }

    func get() -> WallMask? {
        value.withLock { $0 }
    }
}
