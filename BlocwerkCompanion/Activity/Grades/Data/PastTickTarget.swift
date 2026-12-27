import Foundation

/// Where a tick on a boulder goes while a past session is open.
enum PastTickTarget: Equatable {
    /// Into that session: the tick names it.
    case session(ClimbingSession)
    /// Not in its place, or not hung that day: it is a climb of today, and the page says so.
    case today(ClimbingSession)

    /// The session a tick names; nil for one that counts for today.
    var sessionId: UUID? {
        if case .session(let open) = self {
            return open.id
        }
        return nil
    }

    /// The line above the Attempt, Send and Flash buttons.
    var line: String {
        switch self {
        case .session(let open): "Ticks go to \(open.shortDay)"
        case .today(let open): "Counts for today, not for \(open.shortDay)"
        }
    }
}

extension OpenPastSession {
    /// For a boulder of a home wall (`wallId`) or of a gym's section (`gymId`); nil while no past session is open.
    func target(wallId: UUID? = nil, gymId: UUID? = nil, boulderId: UUID) -> PastTickTarget? {
        guard let open = session else {
            return nil
        }
        if let wallId {
            return open.wallId == wallId ? .session(open) : .today(open)
        }
        guard let gymId, open.gymId == gymId else {
            return .today(open)
        }
        // Until the day is read nothing is held back: the instance refuses a boulder that did not hang.
        let hung = day(of: gymId)?.boulders.contains { $0.id == boulderId }
        return hung == false ? .today(open) : .session(open)
    }
}
