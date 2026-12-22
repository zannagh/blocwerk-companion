import Foundation

/// What the pages show of the queue: the writes still waiting, those applied but not read back yet, and the
/// reader's rating.
extension MarkQueue {
    /// The writes on a boulder not sent yet.
    func pending(for boulderId: UUID) -> [QueuedMark] {
        own.filter { $0.boulderId == boulderId }
    }

    /// The writes to show over the documents: the waiting ones after those applied lately.
    func overlay(for boulderId: UUID) -> [QueuedMark] {
        let cutoff = now().addingTimeInterval(-Self.appliedLifetime)
        let applied = recentlyApplied.filter { $0.mark.boulderId == boulderId && $0.at > cutoff && isOwn($0.mark) }.map(\.mark)
        return applied + pending(for: boulderId)
    }

    /// The writes to show over a boulder's activity: those the instance has not listed yet, then the waiting ones.
    func activityOverlay(for boulderId: UUID) -> [QueuedMark] {
        unlisted.filter { $0.mark.boulderId == boulderId && isOwn($0.mark) }.map(\.mark) + pending(for: boulderId)
    }

    /// The reader's rating: the last one waiting or just applied, else the instance's (the mine document), else
    /// the one this iPhone confirmed (an older server sends none).
    func rating(for boulderId: UUID, mine: MineMarks = .none) -> Int? {
        for mark in overlay(for: boulderId).reversed() {
            if case .setRating(let stars) = mark.action {
                return stars
            }
        }
        return mine.knowsRatings ? mine.rating(for: boulderId) : ratings[boulderId]
    }
}
