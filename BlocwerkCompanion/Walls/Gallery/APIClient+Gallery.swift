import Foundation

/// The gallery's tiles as the web shows them: snapshots plus the wall's current and earlier photos.
extension APIClient {
    static func galleryPath(wallId: UUID, skip: Int, take: Int) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/gallery?skip=\(max(0, skip))&take=\(take)"
    }

    /// One page, newest capture first.
    func galleryPage(wallId: UUID, skip: Int, take: Int) async throws -> [GalleryDocumentImage] {
        try await getDocument(Self.galleryPath(wallId: wallId, skip: skip, take: take), as: [GalleryItemResponse].self)
            .map(\.image)
    }
}
