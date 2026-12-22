import Foundation

/// Who logs the sets on the screen, and on which instance.
struct TrainingSeat: Equatable, Hashable, Sendable {
    let instance: String
    let reader: MarkReader

    /// Whether the same person is still there: another key of the same account counts, another instance does not.
    func isStill(_ other: TrainingSeat) -> Bool {
        other.instance == instance && other.reader.owns(Sets(ownerId: reader.accountId, ownerTag: reader.keyTag))
    }

    private struct Sets: OwnedByReader {
        var ownerId: UUID?
        var ownerTag: String?
    }
}
