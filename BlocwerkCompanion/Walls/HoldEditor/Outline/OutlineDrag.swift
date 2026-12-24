import CoreGraphics
import Foundation

/// A finger moving one point of the outline: the outline as it was when the finger came down, and where that was. The
/// point keeps its distance to the finger, so it does not jump under it.
struct OutlineDrag {
    let holdId: UUID
    let from: OutlinePoints
    let index: Int
    /// The handles stay the same ones while the finger is down.
    let handles: [Int]
    let finger: CGPoint
    var hasMoved = false

    /// Where the point is for a finger at `point`.
    func spot(for point: CGPoint) -> CGPoint {
        let start = from.spot(index)
        return CGPoint(x: start.x + point.x - finger.x, y: start.y + point.y - finger.y)
    }

    func moved(to point: CGPoint) -> OutlinePoints {
        from.moving(index, to: spot(for: point), handles: handles)
    }
}
