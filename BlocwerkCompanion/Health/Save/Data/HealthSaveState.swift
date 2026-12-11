import Foundation

/// The "Save to Health" switch of one account, and what was written under it.
struct HealthSaveState: Codable, Equatable, Sendable {
    var isOn = false
    /// The start of the day it was switched on: earlier sessions are never written.
    var since: Date?
    var records: [UUID: HealthSaveRecord] = [:]
    /// Sessions ended on this iPhone, for as long as their workouts are kept in step.
    var ended: [HealthEndedSession] = []
    /// What the last run did with each recent activity; nil in the files of older builds.
    var outcomes: [UUID: HealthSaveEntry]? = nil
    /// Why the last run did not get everything done.
    var problem: String? = nil

    /// Sharing time decides only when one noted session alone shares time with `activity`; with more, only the one its
    /// first item falls in (or that names it) matches.
    func endedHere(_ activity: HealthSyncActivity) -> Bool {
        let byTimes = ended.filter { $0.sharesTime(with: activity) }.count == 1
        return ended.contains { $0.became(activity, byTimes: byTimes) }
    }

    mutating func note(_ session: HealthEndedSession, now: Date) {
        ended.removeAll { $0.end < now.addingTimeInterval(-HealthSaver.longest - 2 * 86_400) }
        ended.append(session)
    }

    /// Off, with the records kept: what was written or deleted is neither doubled nor brought back later.
    mutating func switchOff() {
        isOn = false
        since = nil
    }
}
