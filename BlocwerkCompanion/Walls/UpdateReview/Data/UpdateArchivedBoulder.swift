import Foundation

/// A boulder a wall update puts in the archive, because a hold of it is gone.
struct UpdateArchivedBoulder: Decodable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
}

extension UpdateRunState {
    /// Of an applied update: those still in the archive, on their old holds. One that was reviewed, restored or deleted
    /// since is not listed.
    func waitingInArchive(of boulders: [BouldersDocumentBoulder]) -> [UpdateArchivedBoulder] {
        guard status == Self.done else {
            return []
        }
        let archived = boulders.filter { $0.isArchived && $0.isHistoric && !$0.isDraft }
        return bouldersToArchive.compactMap { listed in
            archived.first { $0.id == listed.id }.map { UpdateArchivedBoulder(id: $0.id, name: $0.name) }
        }
    }
}
