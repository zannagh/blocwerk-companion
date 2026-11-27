import Foundation
import simd

/// T-nut holes every 20 cm and a faint grain, so the video has texture like a real wall.
struct PlywoodPattern {
    static let spacing: Float = 0.2
    static let holeRadius: Float = 0.011

    var right: SIMD3<Float>
    var up: SIMD3<Float>

    func brightness(at point: SIMD3<Float>) -> Float {
        let u = simd_dot(point, right)
        let v = simd_dot(point, up)
        let du = u - (u / Self.spacing).rounded() * Self.spacing
        let dv = v - (v / Self.spacing).rounded() * Self.spacing
        if du * du + dv * dv < Self.holeRadius * Self.holeRadius {
            return 0.25
        }
        return 1 + 0.06 * sin(v * 47 + 3 * sin(u * 5.3))
    }
}
