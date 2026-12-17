import Foundation

/// A wall admin's moderation on one instance: the wall's reports, and deleting anyone's comment on the wall. Every
/// call needs a connection. Deleting anyone's clip goes through `GalleryWriteService.deleteClip`.
protocol WallModerationService: Sendable {
    /// The wall's reports, newest first: only the open ones, or all.
    func reports(wallId: UUID, openOnly: Bool) async throws -> [WallReport]

    /// Closes a report without action.
    func dismiss(wallId: UUID, reportId: UUID) async throws -> WallReport

    /// Deletes the reported comment, clip or photo and closes every open report on it; for a boulder or a person
    /// only marks the report handled.
    func remove(wallId: UUID, reportId: UUID) async throws -> WallReport

    /// Deletes a comment on the wall: the reader's own, or anyone's for a wall admin.
    func deleteComment(wallId: UUID, commentId: UUID) async throws
}
