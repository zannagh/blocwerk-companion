import Foundation

/// One line of "Your logs": a log the instance has, or a go of the reader's it does not list yet.
struct SectionLogRow: Equatable, Identifiable, Sendable {
    let id: UUID
    let type: AscentType
    let at: Date
    var timeIsWallClock = false
    /// Not listed by the instance yet.
    var isQueued = false
    /// Still in the queue, so it can be taken back.
    var isWaiting = false

    /// The reader's goes on their way first, then the instance's logs without those whose delete is on its way.
    static func rows(
        logs: [SectionBoulderLog], overlay: [QueuedMark], waiting: [QueuedMark], reader: UUID?
    ) -> [SectionLogRow] {
        let queued = QueuedGo.goes(in: overlay, waiting: waiting, reader: reader).map {
            SectionLogRow(id: $0.id, type: $0.type, at: $0.at, isQueued: true, isWaiting: $0.isWaiting)
        }
        let deleted = QueuedGo.deletedAttempts(in: overlay)
        let listed = logs.filter { !deleted.contains($0.id) }.map {
            SectionLogRow(id: $0.id, type: $0.type, at: $0.timestamp, timeIsWallClock: $0.timeIsWallClock == true)
        }
        return queued + listed
    }

    /// "Dec 4, 18:30": a picked time is shown as it was picked, anything else in `zone`.
    func time(in zone: TimeZone = .current) -> String {
        ActivityFormat.formatted(at, "MMM d, HH:mm", in: timeIsWallClock ? .gmt : zone)
    }
}
