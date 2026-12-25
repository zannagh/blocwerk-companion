import Synchronization

/// The border as the instance last said it, which the editor reads its one hold from.
final class WallBorderAnswer: Sendable {
    private let points = Mutex<[DocumentPoint]>([])

    var holds: [PanelHold] {
        WallBorderShape.holds(points.withLock { $0 })
    }

    func keep(_ next: [DocumentPoint]) {
        points.withLock { $0 = next }
    }
}
