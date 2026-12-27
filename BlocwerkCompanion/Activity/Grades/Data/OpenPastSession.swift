import Foundation
import Observation

/// The past session that is open for logging, if any: the one thing the red dot (next slice) shows. Read from the
/// instance, so the web and another phone opening or finishing one show here too.
@MainActor
@Observable
final class OpenPastSession {
    private(set) var session: ClimbingSession?

    /// Asks the instance; none open is a 404 there. A read that fails keeps what is known: it says nothing.
    func refresh(using service: any ActivityService) async {
        do {
            session = try await service.loggingSession()
        } catch {
            return
        }
    }

    /// A session this phone just opened.
    func opened(_ session: ClimbingSession) {
        self.session = session
    }
}
