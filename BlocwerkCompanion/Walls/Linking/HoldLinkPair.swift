import Foundation

/// Two holds of two panel photos linked as one physical hold, as the instance stores the link (either order).
struct HoldLinkPair: Hashable, Sendable {
    let a: UUID
    let b: UUID

    func involves(_ hold: UUID) -> Bool {
        a == hold || b == hold
    }

    /// The link's other hold, or nil when `hold` is not in it.
    func partner(of hold: UUID) -> UUID? {
        a == hold ? b : b == hold ? a : nil
    }

    /// Whether this is the link between `x` and `y`, in either order.
    func joins(_ x: UUID, _ y: UUID) -> Bool {
        (a == x && b == y) || (a == y && b == x)
    }

    /// The `pairs` of `GET …/hold-links`; a malformed entry is left out.
    static func from(_ pairs: [[UUID]]) -> [HoldLinkPair] {
        pairs.compactMap { $0.count == 2 ? HoldLinkPair(a: $0[0], b: $0[1]) : nil }
    }
}
