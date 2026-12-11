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
    /// Whether the workouts written before energy was estimated were asked to be written again with it; nil in the
    /// files of older builds.
    var energyBackfilled: Bool? = nil
    /// The climber's count of attempts for a session, given later on its page; it wins over the one given as it ended.
    var counted: [UUID: Int]? = nil

    func endedHere(_ activity: HealthSyncActivity) -> Bool {
        ended.contains { $0.became(activity) }
    }

    /// The climber's own count of attempts for `activity`: from its page, else from when it ended here.
    func entered(_ activity: HealthSyncActivity) -> Int? {
        counted?[activity.id] ?? ended.last(where: { $0.became(activity) })?.attempts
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
