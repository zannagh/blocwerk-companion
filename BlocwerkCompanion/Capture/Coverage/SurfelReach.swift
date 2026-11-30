import Foundation
import simd

/// Whether a frontal view of a surfel is possible from where a person can hold a phone: the
/// top of a tall wall is too high, the underside of a low overhang too close to the floor.
enum SurfelReach {
    /// The lowest a crouching person holds the phone, above the floor, in metres.
    static let lowestPhone: Float = 0.2
    private static let frontalRadians = CoverageRules.frontalDegrees * .pi / 180

    /// - Parameters:
    ///   - height: the highest the phone has been, or can be held.
    ///   - floor: the floor's height, the lowest point of the mesh.
    static func isOutOfReach(_ surfel: Surfel, phoneHeight height: Float, floor: Float) -> Bool {
        let elevation = asin(surfel.normal.y.clampedToUnit)
        let near = CoverageRules.distance.lowerBound
        let far = CoverageRules.distance.upperBound
        // The lowest and the highest camera along a still frontal direction, within range.
        let down = sin(elevation - frontalRadians)
        let lowest = surfel.centre.y + down * (down < 0 ? far : near)
        let up = sin(elevation + frontalRadians)
        let highest = surfel.centre.y + up * (up > 0 ? far : near)
        return lowest > height || highest < floor + lowestPhone
    }

    /// The sharpest view possible from the reachable heights, with some slack: green asks no more.
    /// Seen from a gap g below, the best is from g out, at 45°: √2·g away.
    static func reachableMillimetresPerPixel(_ surfel: Surfel, phoneHeight height: Float, focalLength: Float) -> Float {
        let gap = max(surfel.centre.y - height, CoverageRules.distance.lowerBound)
        return Float(2).squareRoot() * gap * 1000 / focalLength * 1.25
    }
}
