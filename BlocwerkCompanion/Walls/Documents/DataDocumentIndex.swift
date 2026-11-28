import Foundation

/// `GET /api/walls/{w}/docs`: the reader's data documents of a wall, by kind and sha.
struct DataDocumentIndex: Codable, Hashable, Sendable {
    let cursor: String
    let docs: [DataDocumentEntry]

    func sha(of kind: DataDocumentKind) -> String? {
        docs.first { $0.kind == kind.rawValue }?.sha
    }
}
