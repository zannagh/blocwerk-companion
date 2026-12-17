import Foundation

extension ModerationStore {
    /// Whether an item is hidden from the reader: they reported it, or blocked whom it is by.
    func hides(_ itemId: UUID, by authorId: UUID?) -> Bool {
        reported.contains(itemId) || isBlocked(authorId)
    }

    func visible(_ comments: [CommentsDocumentComment]) -> [CommentsDocumentComment] {
        comments.filter { !hides($0.id, by: $0.author.id) }
    }

    func visible(_ videos: [BetaVideo]) -> [BetaVideo] {
        videos.filter { !hides($0.id, by: $0.uploadedByUserId) }
    }

    /// Gallery photos carry no uploader: only reported ones are hidden.
    func visible(_ images: [GalleryDocumentImage]) -> [GalleryDocumentImage] {
        images.filter { !reported.contains($0.id) }
    }

    func visible(_ entries: [ActivityEntry]) -> [ActivityEntry] {
        entries.filter { !isBlocked($0.userId) }
    }

    /// The scope of the account signed in on `instance`: its cache partition and the account id.
    static func scope(instance: URL?, accountId: UUID?) -> String? {
        guard let instance, let accountId else {
            return nil
        }
        return "\(WallCaches.partition(for: instance))-\(WallPaths.id(accountId))"
    }
}
