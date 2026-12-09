import Foundation

/// The `boulders` document: every boulder of a wall the reader's class may see.
struct BouldersDocument: Codable, Hashable, Sendable {
    let v: Int
    let wallId: UUID
    let boulders: [BouldersDocumentBoulder]
    /// The wall's own styles, hidden ones included; absent when it has none (and from an older instance).
    var wallStyles: [BouldersDocumentStyle]? = nil

    /// The wall's styles: the built-in ones, then its own.
    var styleCatalog: BoulderStyleCatalog {
        BoulderStyleCatalog(own: wallStyles ?? [])
    }

    /// The wall's own hold types, hidden ones included; absent when it has none (and from an older instance).
    var wallHoldTypes: [BouldersDocumentHoldType]? = nil

    /// The wall's hold types: the built-in ones, then its own.
    var holdTypeCatalog: BoulderHoldTypeCatalog {
        BoulderHoldTypeCatalog(own: wallHoldTypes ?? [])
    }
}
