import Foundation

/// One scan being uploaded (or uploaded) from this iPhone to a wall. The instance's begin answer is the record of what
/// arrived; this only remembers what to resume and where.
struct ScanUploadRecord: Codable, Equatable, Identifiable, OwnedByReader, Sendable {
    var scanId: UUID
    /// The scan's folder under `Documents/Scans`.
    var folderName: String
    var wallId: UUID
    var wallName: String
    /// The instance, as `WallCaches.partition(for:)` names it, and its host for the screen.
    var instance: String
    var instanceHost: String
    var allowsCellular: Bool
    var startedAt: Date
    var status: ScanUploadStatus
    /// The instance already received this scan, with the manifest as it was before (the photos changed since): it
    /// can only go again as a new scan. Optional, so records saved before it are still read.
    var serverHasOlderVersion: Bool?
    /// Whose upload it is: it goes on only with a key of this person. Nil in records of older versions.
    var ownerId: UUID?
    var ownerTag: String?

    var id: UUID { scanId }
}
