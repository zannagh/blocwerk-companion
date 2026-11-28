import Foundation

/// One line of the boulder's History: a go the instance has, one it just applied (shown until the wall is read
/// again), or one still waiting in the queue.
struct HistoryEntry: Hashable, Identifiable {
    let id: UUID
    let type: AscentType
    let at: Date
    /// True while the go waits to be sent; deleting it takes it out of the queue.
    let isWaiting: Bool
    /// False for a go just applied (its id on the instance is not known until the wall is read again) and for
    /// another climber's.
    var canDelete = true
    /// Who climbed it: "You", or the climber's name.
    var who = "You"

    /// The reader's goes on the boulder, newest first: the waiting and just-applied ones from the queue, then the
    /// logged ones without those whose delete is queued and those a queued log already stands for.
    static func merge(logged: [AttemptRecord], waiting: [QueuedMark], applied: [QueuedMark] = []) -> [HistoryEntry] {
        var hidden = Set<UUID>()
        var fromQueue: [HistoryEntry] = []
        for (mark, isWaiting) in applied.map({ ($0, false) }) + waiting.map({ ($0, true) }) {
            switch mark.action {
            case .deleteAttempt(let id):
                hidden.insert(id)
            case .logAttempt(let type, let requestId, let at):
                fromQueue.append(HistoryEntry(id: mark.id, type: type, at: at, isWaiting: isWaiting, canDelete: isWaiting))
                hidden.formUnion(logged.filter { $0.clientRequestId == requestId }.map(\.id))
            default:
                break
            }
        }
        let shown = logged.filter { !hidden.contains($0.id) }
            .map { HistoryEntry(id: $0.id, type: $0.ascent, at: $0.timestamp, isWaiting: false) }
        return (fromQueue + shown).sorted { $0.at > $1.at }
    }

    /// Everyone's goes, as the web's History: the reader's own as "You" with ×, the others by name, and the
    /// reader's goes still in the queue.
    static func merge(everyone: [BoulderLogEntry], waiting: [QueuedMark], applied: [QueuedMark] = []) -> [HistoryEntry] {
        let own = merge(logged: [], waiting: waiting, applied: applied)
        let deleted = Set(waiting.compactMap { mark -> UUID? in
            if case .deleteAttempt(let id) = mark.action {
                return id
            }
            return nil
        })
        let logged = everyone.filter { !deleted.contains($0.id) }.map { entry in
            HistoryEntry(
                id: entry.id, type: entry.ascent, at: entry.timestamp, isWaiting: false, canDelete: entry.mine,
                who: entry.mine ? "You" : entry.userName)
        }
        return (own + logged).sorted { $0.at > $1.at }
    }
}
