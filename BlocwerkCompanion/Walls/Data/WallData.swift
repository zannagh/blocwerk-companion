import Foundation

/// One wall as the screens read it. A kind the reader cannot get (holds, boulders, comments) is nil, and the
/// screens say so instead of showing it as empty.
struct WallData: Hashable, Sendable {
    let wall: WallDocument
    let holds: HoldsDocument?
    let boulders: BouldersDocument?
    let comments: CommentsDocument?
    let mine: MineMarks
    /// Whether the reader's marks could be read (a signed-in reader); the "by me" filters need them.
    var hasMarks = false
    /// The docs index's cursor: every feed change at or below it is in these documents.
    var cursor: String?
    /// When what is shown was saved, if the instance could not be reached; nil for a fresh read.
    var savedAt: Date?
    /// The photos and holds are those of the saved copy, not just a part beside them.
    var isIndexSaved = false

    var visibleBoulders: [BouldersDocumentBoulder] {
        boulders?.boulders ?? []
    }

    /// The wall's styles (the built-in ones without a boulders document).
    var styleCatalog: BoulderStyleCatalog {
        boulders?.styleCatalog ?? .builtIn
    }

    /// The wall's hold types (the built-in ones without a boulders document, or from an older instance).
    var holdTypeCatalog: BoulderHoldTypeCatalog {
        boulders?.holdTypeCatalog ?? .builtIn
    }

    /// The hold types the wall offers: its types but the hidden ones (the browser's cards). A chip row also offers a
    /// hidden one the boulder has, through `holdTypeCatalog.offered(current:)`.
    var holdTypeOptions: [BoulderStyleOption] {
        holdTypeCatalog.offered()
    }

    /// A boulder's comments, oldest first, as the document lists them.
    func comments(for boulderId: UUID) -> [CommentsDocumentComment] {
        comments?.comments.filter { $0.boulderId == boulderId } ?? []
    }
}
