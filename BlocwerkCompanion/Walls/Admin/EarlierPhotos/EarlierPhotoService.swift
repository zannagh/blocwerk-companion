import Foundation

/// A wall's earlier photos, for its admins. A removal is never queued: it cannot be undone, so it happens for the tap or
/// not at all.
protocol EarlierPhotoService: Sendable {
    /// Newest first; nil on an older server, or for a reader who is no admin.
    func photos(wallId: UUID) async throws -> [EarlierPhoto]?
    /// Removes one for good; also fine when it is removed already.
    func remove(wallId: UUID, _ photo: EarlierPhoto) async throws -> EarlierPhotoRemoval
}
