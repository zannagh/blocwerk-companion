import Foundation

/// A go of the reader's that the instance's activity does not list yet: waiting in the queue, or just applied and not
/// read back.
struct QueuedGo: Hashable, Identifiable {
    let id: UUID
    let type: AscentType
    let at: Date
    var laps: Int? = nil
    /// True while it waits to be sent; only then can it be taken back.
    let isWaiting: Bool

    /// The reader's goes among a boulder's queued writes, newest first. The queue may still hold those of another
    /// account whose key stopped working on this iPhone: they are not the reader's and are left out.
    static func goes(in overlay: [QueuedMark], waiting: [QueuedMark], reader: UUID?) -> [QueuedGo] {
        let waitingIds = Set(waiting.map(\.id))
        return overlay.compactMap { mark in
            let isSomeoneElses = mark.ownerId != nil && reader != nil && mark.ownerId != reader
            guard !isSomeoneElses, case .logAttempt(let type, _, let at, let laps, _) = mark.action else {
                return nil
            }
            return QueuedGo(id: mark.id, type: type, at: at, laps: laps, isWaiting: waitingIds.contains(mark.id))
        }
        .sorted { $0.at > $1.at }
    }

    /// The logged goes whose delete is queued or just applied: their rows are gone already.
    static func deletedAttempts(in overlay: [QueuedMark]) -> Set<UUID> {
        Set(overlay.compactMap { mark in
            if case .deleteAttempt(let id) = mark.action {
                return id
            }
            return nil
        })
    }
}
