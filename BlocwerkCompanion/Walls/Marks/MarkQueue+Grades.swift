import Foundation

/// The reader's climbs by grade in a gym, as its page shows them over the instance's list.
extension MarkQueue {
    /// Those sent and not read back yet, and those waiting, newest first.
    func gradeClimbs(in gymId: UUID) -> [QueuedGradeClimb] {
        let sent = unlisted.map(\.mark).filter { $0.wallId == gymId && isOwn($0) }
        let waiting = own.filter { $0.wallId == gymId }
        let climbs = sent.compactMap { QueuedGradeClimb($0, isWaiting: false) }
            + waiting.compactMap { QueuedGradeClimb($0, isWaiting: true) }
        return climbs.sorted { $0.at > $1.at }
    }

    /// The instance answered a read of the gym's climbs started then: it lists what was sent before.
    func listedGradeClimbs(in gymId: UUID, readStartedAt: Date) {
        for mark in unlisted.map(\.mark) where mark.wallId == gymId {
            if case .logGrade = mark.action {
                listed(mark.boulderId, readStartedAt: readStartedAt)
            }
        }
    }
}
