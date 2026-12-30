import Foundation

/// The reader's climbs that a read of a gym's boulders does not have yet.
extension MarkQueue {
    /// The best climb on each boulder of those still waiting and those the instance applied since the read that is shown
    /// (`readAt`, when it started). One that was refused or taken back is in neither, so nothing of it stays.
    /// `onPastDay`: only climbs logged into a past session, for a gym shown as it was on that day.
    func climbs(since readAt: Date, onPastDay: Bool = false) -> [UUID: AscentType] {
        let applied = unlisted.filter { $0.at >= readAt && isOwn($0.mark) }.map(\.mark)
        return (applied + own).reduce(into: [:]) { best, mark in
            guard case .logAttempt(let type, _, _, _, let pastSessionId) = mark.action, !onPastDay || pastSessionId != nil else {
                return
            }
            if type.beats(best[mark.boulderId]) {
                best[mark.boulderId] = type
            }
        }
    }
}

extension AscentType {
    /// A flash over a send over an attempt over nothing.
    func beats(_ other: AscentType?) -> Bool {
        let order: [AscentType?] = [nil, .attempt, .send, .flash]
        return order.firstIndex(of: self)! > order.firstIndex(of: other)!
    }
}
