import Foundation

/// The `holds` document: every live hold of a wall.
struct HoldsDocument: Codable, Hashable, Sendable {
    let v: Int
    let wallId: UUID
    let generation: Int
    let holds: [HoldsDocumentHold]
}
