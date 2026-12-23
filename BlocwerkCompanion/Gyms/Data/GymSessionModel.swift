import Foundation
import Observation

/// Before a climb is logged in a gym: which session is open, and starting one there.
@MainActor
@Observable
final class GymSessionModel {
    /// The open session, somewhere else; nil for none.
    private(set) var elsewhere: ClimbingSession?
    private(set) var hasRead = false
    private(set) var isStarting = false
    private(set) var error: String?

    private let gymId: UUID
    private let service: any ActivityService
    /// Kept until a start is answered: one whose answer was lost is then not started twice.
    @ObservationIgnored private var requestId = UUID()
    /// The session a start may have ended while its answer was lost.
    @ObservationIgnored private var maybeEnded: HealthEndedSession?
    @ObservationIgnored private var ended: HealthEndedSession?

    init(gymId: UUID, service: any ActivityService) {
        self.gymId = gymId
        self.service = service
    }

    /// Asks which session is open; answers the one in this gym, if it is that.
    func read() async -> ClimbingSession? {
        (hasRead, error) = (false, nil)
        do {
            return take(try await service.activeSession())
        } catch {
            self.error = ActivityError.message(for: error, doing: "check for a running session")
            return nil
        }
    }

    /// Starts a session here in place of the one that was shown; answers it. The start ends an open session, so the
    /// instance is asked first: only the one that was shown is ended.
    func start() async -> ClimbingSession? {
        guard hasRead, !isStarting else {
            return nil
        }
        (isStarting, error) = (true, nil)
        defer { isStarting = false }
        let shown = elsewhere
        do {
            if let here = take(try await service.activeSession()) {
                return here
            }
            guard elsewhere?.id == shown?.id else {
                error = ActivityViewModel.sessionChanged
                return nil
            }
        } catch {
            self.error = Self.message(for: error)
            return nil
        }
        let replaced = shown.map { HealthEndedSession(start: $0.startedAt, end: .now) }
        do {
            let started = try await service.startGymSession(gymId: gymId, clientRequestId: requestId)
            requestId = UUID()
            (ended, maybeEnded) = (replaced, nil)
            return started
        } catch {
            if GradeLogError.mayHaveArrived(error, before: false) {
                maybeEnded = replaced
            }
            self.error = Self.message(for: error)
            return nil
        }
    }

    /// The session that a start here ended, once: "Save to Health" hears of it when the sheet has gone, as it may ask for
    /// the attempts in one of its own.
    func takeEnded() -> HealthEndedSession? {
        defer { ended = nil }
        return ended
    }

    /// The session if it is in this gym; any other is kept to be shown.
    private func take(_ live: ClimbingSession?) -> ClimbingSession? {
        hasRead = true
        guard let live, live.gymId == gymId else {
            elsewhere = live
            return nil
        }
        // It may be the start whose answer was lost: the next one must not repeat it.
        requestId = UUID()
        (ended, maybeEnded, elsewhere) = (maybeEnded, nil, nil)
        return live
    }

    private static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(404): "This gym takes no sessions."
        default: ActivityError.message(for: error, doing: "start the session")
        }
    }
}
