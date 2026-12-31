import Foundation
import simd

/// How fast the camera moves between two looks.
struct Motion: Equatable, Sendable {
    /// Metres per second.
    var speed: Float = 0
    /// Radians per second.
    var turn: Float = 0

    init(from: simd_float4x4?, to: simd_float4x4, seconds: TimeInterval) {
        guard let from, seconds > 0 else {
            return
        }
        let way = to.columns.3 - from.columns.3
        let between = simd_quatf(from).inverse * simd_quatf(to)
        speed = simd_length(way) / Float(seconds)
        turn = 2 * acos(min(1, abs(between.real))) / Float(seconds)
    }
}
