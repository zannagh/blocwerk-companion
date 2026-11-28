import Foundation

/// The `boulders` document: every boulder of a wall the reader's class may see.
struct BouldersDocument: Codable, Hashable, Sendable {
    let v: Int
    let wallId: UUID
    let boulders: [BouldersDocumentBoulder]
}
