import Foundation
import simd

/// From which sides the hold was seen: one field in front, 8 in a ring round it and 12 in an outer ring.
struct HoldCoverage: Equatable, Sendable {
    struct Field: Hashable, Sendable {
        var ring: Int
        var index: Int
    }

    static let fieldsPerRing = [1, 8, 12]
    /// Where each ring ends, in degrees away from straight ahead.
    static let ringEnds: [Float] = [18, 45, 78]
    static let all = fieldsPerRing.indices.flatMap { ring in
        (0..<fieldsPerRing[ring]).map { Field(ring: ring, index: $0) }
    }

    private(set) var seen: Set<Field> = []

    /// Enough for a whole shape: a few fields can be out of reach, for example near the floor.
    var isEnough: Bool { seen.count >= 16 }

    var isComplete: Bool { seen.count == Self.all.count }

    mutating func add(_ direction: SIMD3<Float>) {
        if let field = Self.field(of: direction) {
            seen.insert(field)
        }
    }

    /// - Parameter direction: from the hold to the camera, in the hold's own axes. Nil from too flat a side.
    static func field(of direction: SIMD3<Float>) -> Field? {
        let angle = acos(simd_clamp(simd_normalize(direction).z, -1, 1)) * 180 / .pi
        guard let ring = ringEnds.firstIndex(where: { angle <= $0 }) else {
            return nil
        }
        let count = fieldsPerRing[ring]
        let turn = atan2(direction.y, direction.x) / (2 * .pi) + 1
        return Field(ring: ring, index: Int((turn * Float(count)).rounded()) % count)
    }
}
