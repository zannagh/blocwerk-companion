import Foundation

/// An unsaved session on this iPhone and the person who logged it.
struct StoredTrainingDraft: Codable, Equatable, Identifiable, OwnedByReader, Sendable {
    /// The session's `clientRequestId`.
    let id: UUID
    let kind: TrainingKind
    /// The `HangboardDraft` or `PullupDraft`, encoded.
    let payload: Data
    /// Nil for one an older version left.
    var savedAt: Date?
    var ownerId: UUID?
    var ownerTag: String?
    /// The draft's own.
    var revision: Int?
    /// The session on the instance, once an earlier state of it was saved there.
    var savedId: UUID?
    /// True for a session that was discarded and that the instance has not been told about yet; `payload` is empty.
    var thrownAway: Bool?

    var isUnsent: Bool {
        thrownAway != true
    }
}
