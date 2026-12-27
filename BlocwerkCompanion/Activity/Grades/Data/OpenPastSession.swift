import Foundation
import Observation

/// The past session that is open for logging, if any: what the red dot in the bar shows. Read from the instance, so the
/// web and another phone opening or finishing one show here too.
@MainActor
@Observable
final class OpenPastSession {
    private(set) var session: ClimbingSession?
    /// What hung in the session's gym on its day; nil for a session on a wall or in no place, or until it is read.
    private(set) var gymDay: GymDay?
    private(set) var isFinishing = false
    /// Why the last "Finish logging" did not work.
    private(set) var error: String?
    /// Counts the switches to another instance or account: an answer for the one before is dropped.
    @ObservationIgnored private var era = 0
    /// The session `gymDay` was read for.
    @ObservationIgnored private var dayOf: UUID?

    /// Asks the instance; none open is a 404 there. A read that fails keeps what is known: it says nothing.
    func refresh(using service: any ActivityService) async {
        let asked = era
        do {
            let answer = try await service.loggingSession()
            if asked == era {
                session = answer
                dropDayOfOther()
            }
        } catch {
            return
        }
    }

    /// A session this phone just opened.
    func opened(_ session: ClimbingSession) {
        self.session = session
        dropDayOfOther()
    }

    /// What hung in the open session's gym on its day, read again each time (its ticks show as logged that day). A read
    /// that fails keeps the last one; an instance without the route has none, and the gym shows as it is now.
    func readDay(using gyms: (any GymService)?, zone: TimeZone) async {
        guard let open = session, let gymId = open.gymId, let gyms else {
            return
        }
        let asked = era
        let day = try? await gyms.day(.today(now: open.startedAt, in: zone), of: gymId)
        if asked == era, session?.id == open.id {
            gymDay = day
            dayOf = day == nil ? nil : open.id
        }
    }

    /// The gym's day, for the page of that gym only.
    func day(of gymId: UUID) -> GymDay? {
        session?.gymId == gymId && dayOf == session?.id ? gymDay : nil
    }

    /// Closes it for logging. One the instance does not know (404) is not open any more either.
    func finish(using service: (any ActivityService)?) async {
        guard let service, let open = session, !isFinishing else {
            return
        }
        let asked = era
        isFinishing = true
        error = nil
        defer { isFinishing = false }
        do {
            do {
                _ = try await service.finishLogging(open.id)
            } catch APIError.status(404) {}
            if asked == era, session?.id == open.id {
                session = nil
            }
            NotificationCenter.default.post(name: .climbingSessionChanged, object: nil)
        } catch is CancellationError {
            return
        } catch APIError.rejected(let message) {
            error = message
        } catch {
            self.error = ActivityError.message(for: error, doing: "finish logging")
        }
    }

    /// Another instance or account, or signed out: nothing is known.
    func clear() {
        era += 1
        session = nil
        gymDay = nil
        error = nil
    }

    private func dropDayOfOther() {
        if dayOf != session?.id {
            gymDay = nil
        }
    }
}
