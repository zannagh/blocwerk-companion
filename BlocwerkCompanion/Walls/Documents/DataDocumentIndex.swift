import Foundation

/// `GET /api/walls/{w}/docs`: the reader's data documents of a wall, by kind and sha.
struct DataDocumentIndex: Codable, Hashable, Sendable {
    let cursor: String
    let docs: [DataDocumentEntry]
    /// The shas of the wall's photos that were removed for good, kept there for ever; nil while there are none.
    var removedPhotos: [String]?

    func sha(of kind: DataDocumentKind) -> String? {
        docs.first { $0.kind == kind.rawValue }?.sha
    }
}
