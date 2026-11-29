import Foundation
import simd

/// Decides which mesh anchor updates are logged. ARKit sends updates many times a second; a line
/// is kept when the anchor moved (ARKit corrected drift) or, at most once a second, when its
/// geometry changed.
struct AnchorLogFilter: Sendable {
    /// Largest change of any transform element that counts as a move (0.1 mm, or about 0.006°).
    static let moveThreshold: Float = 0.0001
    static let geometryInterval: TimeInterval = 1

    private var last: [UUID: LoggedAnchor] = [:]

    mutating func shouldLog(_ anchor: LoggedAnchor) -> Bool {
        guard let previous = last[anchor.id] else {
            last[anchor.id] = anchor
            return true
        }
        let moved = Self.distance(previous.transform, anchor.transform) > Self.moveThreshold
        let reshaped = previous.vertexCount != anchor.vertexCount
            && anchor.time - previous.time >= Self.geometryInterval
        guard moved || reshaped else {
            return false
        }
        last[anchor.id] = anchor
        return true
    }

    mutating func forget(_ id: UUID) {
        last[id] = nil
    }

    private static func distance(_ a: simd_float4x4, _ b: simd_float4x4) -> Float {
        let columns = [a.columns.0 - b.columns.0, a.columns.1 - b.columns.1, a.columns.2 - b.columns.2, a.columns.3 - b.columns.3]
        return columns.map { simd_reduce_max(simd_abs($0)) }.max() ?? 0
    }
}
