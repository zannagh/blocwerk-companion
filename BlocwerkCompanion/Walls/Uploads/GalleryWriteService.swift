import Foundation

/// Deleting what the member may delete: a wall's uploaded photo (admins) and their own beta clip. Adding goes through
/// the upload center.
protocol GalleryWriteService: Sendable {
    func deletePhoto(wallId: UUID, imageId: UUID) async throws
    func deleteClip(at place: BoulderPlace, boulderId: UUID, videoId: UUID) async throws
}
