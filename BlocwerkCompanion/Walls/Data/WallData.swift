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

    var visibleBoulders: [BouldersDocumentBoulder] {
        boulders?.boulders ?? []
    }

    /// The wall's styles (the built-in ones without a boulders document).
    var styleCatalog: BoulderStyleCatalog {
        boulders?.styleCatalog ?? .builtIn
    }

    /// The hold types the wall offers. Today every wall has the built-in ones; a wall's own list will come from its
    /// documents, and every chip row and browser page already reads it from here.
    var holdTypeOptions: [BoulderStyleOption] {
        BoulderHoldTypeFlags.all
    }

    /// A boulder's comments, oldest first, as the document lists them.
    func comments(for boulderId: UUID) -> [CommentsDocumentComment] {
        comments?.comments.filter { $0.boulderId == boulderId } ?? []
    }
}
