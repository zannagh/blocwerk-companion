import Foundation
import simd

/// What the mesh anchor log keeps of one anchor at one time.
struct LoggedAnchor: Sendable {
    var id: UUID
    var time: TimeInterval
    var transform: simd_float4x4
    var vertexCount: Int
    var faceCount: Int
}
