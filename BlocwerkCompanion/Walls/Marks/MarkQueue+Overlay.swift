import Foundation

/// What the pages show of the queue: the writes still waiting, those applied but not read back yet, and the
/// reader's rating.
extension MarkQueue {
    /// The writes on a boulder not sent yet.
    func pending(for boulderId: UUID) -> [QueuedMark] {
        entries.filter { $0.boulderId == boulderId }
    }

    /// The writes to show over the documents: the waiting ones after those applied lately.
    func overlay(for boulderId: UUID) -> [QueuedMark] {
        let cutoff = now().addingTimeInterval(-Self.appliedLifetime)
        let applied = recentlyApplied.filter { $0.mark.boulderId == boulderId && $0.at > cutoff }.map(\.mark)
        return applied + pending(for: boulderId)
    }

    /// The reader's rating: the last one waiting or just applied, else the confirmed one.
    func rating(for boulderId: UUID) -> Int? {
        for mark in overlay(for: boulderId).reversed() {
            if case .setRating(let stars) = mark.action {
                return stars
            }
        }
        return ratings[boulderId]
    }
}
