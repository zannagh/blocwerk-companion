import Foundation
import Observation

/// The past session that is open for logging, if any: what the red dot in the bar shows. Read from the instance, so the
/// web and another phone opening or finishing one show here too.
@MainActor
@Observable
final class OpenPastSession {
    private(set) var session: ClimbingSession?
    private(set) var isFinishing = false
    /// Why the last "Finish logging" did not work.
    private(set) var error: String?
    /// Counts the switches to another instance or account: an answer for the one before is dropped.
    @ObservationIgnored private var era = 0

    /// Asks the instance; none open is a 404 there. A read that fails keeps what is known: it says nothing.
    func refresh(using service: any ActivityService) async {
        let asked = era
        do {
            let answer = try await service.loggingSession()
            if asked == era {
                session = answer
            }
        } catch {
            return
        }
    }

    /// A session this phone just opened.
    func opened(_ session: ClimbingSession) {
        self.session = session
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
        error = nil
    }
}
