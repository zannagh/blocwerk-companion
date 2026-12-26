import CoreGraphics

/// A point of a floor.
struct GymMapPoint: Codable, Hashable, Sendable {
    let x: Double
    let y: Double

    var cg: CGPoint { CGPoint(x: x, y: y) }
}
