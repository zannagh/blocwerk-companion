import Foundation

/// Whose a saved scan is, on the instance they were signed in to. Kept beside the scans, not in them: a shared or
/// uploaded scan does not carry it.
struct ScanOwner: Codable, Equatable, OwnedByReader, Sendable {
    var ownerId: UUID?
    var ownerTag: String?
    /// The instance, as `WallCaches.partition(for:)` names it.
    var instance: String

    init(_ reader: MarkReader, instance: String) {
        self.instance = instance
        setOwner(reader)
    }
}
