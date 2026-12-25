import UIKit

/// What the heat map of one photo is painted from: its used holds, and the most boulders any hold of the wall is part of,
/// so that every photo has the same scale.
struct HoldHeat: Equatable, Sendable {
    struct Point: Equatable, Sendable {
        let x: Double
        let y: Double
        let radius: Double
        let count: Int
    }

    let points: [Point]
    let max: Int

    /// Off the main actor: it takes longer than a frame.
    @concurrent func painted(on photo: CGSize) async -> UIImage? {
        HeatField.image(
            holds: points.map { (x: $0.x, y: $0.y, radius: $0.radius, count: $0.count) }, max: max,
            aspect: Double(photo.width / Swift.max(photo.height, 1))
        ).map { UIImage(cgImage: $0) }
    }
}
