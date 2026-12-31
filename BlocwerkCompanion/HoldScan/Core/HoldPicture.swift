import Foundation
import simd

/// What is known about one picture of the app's own guide. Written next to the picture as soon as it is taken, so a
/// picture never waits for the end of the capture to become usable.
struct HoldPicture: Codable, Equatable, Sendable {
    /// Counts from 1. The files are called after it.
    var number: Int
    var takenAt: Date
    /// Camera to world, 16 values by column (ARKit: x right, y up, looking along -z).
    var pose: [Float]
    var focalLength: SIMD2<Float>
    var principalPoint: SIMD2<Float>
    var width: Int
    var height: Int
    var depthWidth: Int?
    var depthHeight: Int?

    var name: String { String(format: "%04d", number) }
    var imageFile: String { name + ".heic" }
    /// Metres as 32 bit floats, row by row.
    var depthFile: String { name + ".depth" }
    var detailsFile: String { name + ".json" }

    var transform: simd_float4x4? {
        guard pose.count == 16 else {
            return nil
        }
        let columns = (0..<4).map { SIMD4(pose[$0 * 4], pose[$0 * 4 + 1], pose[$0 * 4 + 2], pose[$0 * 4 + 3]) }
        return simd_float4x4(columns)
    }
}
