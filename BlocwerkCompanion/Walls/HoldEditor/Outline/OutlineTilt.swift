import CoreGraphics
import Foundation

/// A finger tilting the picked hold's outline as if it were a plate, by the web's rule. Photo points are 0..1 per axis,
/// so a way on the screen counts for less the closer the photo is.
struct OutlineTilt {
    /// Radians for a way of the whole photo.
    private static let gain = 16.0
    static let limit = 1.2
    /// How much what comes nearer grows.
    private static let depth = 0.8

    let holdId: UUID
    /// The outline as it was when the finger came down.
    private let from: OutlinePoints
    private let finger: CGPoint
    /// What the hold has: the old outline until the finger has moved.
    var outline: HoldShape
    var hasMoved = false

    init(on hold: EditedHold, at finger: CGPoint) {
        holdId = hold.id
        from = OutlinePoints(hold)
        outline = hold.outline
        self.finger = finger
    }

    /// The outline for a finger at `point`; nil when a corner would come too near to be drawn.
    func shape(for point: CGPoint) -> HoldShape? {
        let angleY = Self.limited((point.x - finger.x) * Self.gain)
        let angleX = Self.limited(-(point.y - finger.y) * Self.gain)
        let points = from.points.compactMap { Self.tilted($0, angleX: angleX, angleY: angleY) }
        guard points.count == from.points.count else {
            return nil
        }
        return from.isSmooth ? HoldShape(through: points) : HoldShape(corners: points)
    }

    static func tilted(_ point: DocumentPoint, angleX: Double, angleY: Double) -> DocumentPoint? {
        let y = point.dy * cos(angleX), z = point.dy * sin(angleX)
        let x = point.dx * cos(angleY) + z * sin(angleY)
        let away = -point.dx * sin(angleY) + z * cos(angleY)
        let scale = 1 / (1 + depth * away)
        return scale.isFinite && scale > 0 ? DocumentPoint(dx: x * scale, dy: y * scale) : nil
    }

    private static func limited(_ angle: Double) -> Double {
        min(max(angle, -limit), limit)
    }
}
