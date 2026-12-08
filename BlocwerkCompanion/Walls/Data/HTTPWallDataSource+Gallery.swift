import Foundation

extension HTTPWallDataSource {
    /// The web's tiles; nil on an instance without the route (a 404), and then the `gallery` document is shown.
    func galleryPage(_ wallId: UUID, skip: Int, take: Int) async throws -> [GalleryDocumentImage]? {
        do {
            return try await client.galleryPage(wallId: wallId, skip: skip, take: take)
        } catch APIError.status(404) {
            return nil
        }
    }
}
