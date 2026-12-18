import Foundation

/// What the read of a boulder's older state depends on: it is read again when one of these changes.
struct BoulderThenRead: Hashable, Sendable {
    let boulderId: UUID
    /// The boulder needs a look, so the switch may be offered.
    let wanted: Bool
    let wallGeneration: Int
    let source: String?
}
