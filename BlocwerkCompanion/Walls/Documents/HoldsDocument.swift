import Foundation

/// The `holds` document: every live hold of a wall.
struct HoldsDocument: Codable, Hashable, Sendable {
    let v: Int
    let wallId: UUID
    let generation: Int
    let holds: [HoldsDocumentHold]
    /// The hold products its holds are, as the reader may see them; nil when none (or from an older instance).
    var products: [HoldsDocumentProduct]? = nil
}
