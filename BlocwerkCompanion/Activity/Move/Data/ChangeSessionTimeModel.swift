import Foundation
import Observation

/// The sheet "Change day or length": the times of the session's own form (`PastSessionModel`), starting from the
/// session's values, and one PUT. A refusal stays as one line under the buttons; nothing is queued.
@MainActor
@Observable
final class ChangeSessionTimeModel {
    static let olderMessage = "This instance cannot change the day or length of a session yet."
    static let offlineMessage = "No connection, so the session was not changed. Please try again."

    /// The day, start and length, as in "Log a past session".
    let times: PastSessionModel
    private(set) var isBusy = false
    private(set) var error: String?
    /// The change went out and was answered, but the answer could not be read: the session is probably moved.
    private(set) var answerUnreadable = false

    let target: SessionTimeTarget
    private let service: any ActivityService
    private let zone: TimeZone

    init(
        target: SessionTimeTarget, service: any ActivityService, zone: TimeZone = .current,
        now: @escaping () -> Date = { .now }
    ) {
        self.target = target
        self.service = service
        self.zone = zone
        times = PastSessionModel(service: service, timeZone: zone, now: now)
        times.pick(start: target.startedAt)
        if PastSessionModel.lengths.contains(target.minutes) {
            times.pick(length: target.minutes)
        } else {
            times.typeLength()
            times.type(length: String(target.minutes))
        }
    }

    /// What is sent: the start to the minute with the phone's offset, and the length.
    func request(minutes: Int) -> SessionTimeRequest {
        let start = Date(timeIntervalSince1970: (times.start.timeIntervalSince1970 / 60).rounded(.down) * 60)
        return SessionTimeRequest(startedAt: PastSessionRequest.instant(start, in: zone), minutes: minutes)
    }

    /// Nil when the times are not valid, it was refused or not sent (`error` or the card says why), or the answer was
    /// unreadable (`answerUnreadable`).
    func move() async -> SessionTimeMove? {
        guard !isBusy, let minutes = times.validTimes() else {
            return nil
        }
        isBusy = true
        error = nil
        answerUnreadable = false
        defer { isBusy = false }
        do {
            return try await service.changeSessionTime(target.id, to: request(minutes: minutes))
        } catch is DecodingError {
            answerUnreadable = true
            return nil
        } catch {
            self.error = Self.line(for: error, service: service)
            return nil
        }
    }

    /// Sends the old times back (`from` as it came); the toast says how it went: "Moved back." or the refusal.
    static func moveBack(
        _ move: SessionTimeMove, of id: UUID, using service: any ActivityService
    ) async -> (text: String, session: ClimbingSession?) {
        do {
            let back = try await service.changeSessionTime(id, to: move.from)
            return ("Moved back.", back.session)
        } catch {
            return (line(for: error, service: service), nil)
        }
    }

    private static func line(for error: any Error, service: any ActivityService) -> String {
        switch error {
        case APIError.rejected(let message):
            return message
        case APIError.rateLimited, APIError.status(429):
            return "The session was not changed: too many requests. Wait a moment and try again."
        case is APIError:
            if ClimbMoveSupport.isOlderServer(error) {
                SessionTimeSupport.shared.markOlder(service)
                return olderMessage
            }
            return "The session was not changed: the instance refused it."
        case is DecodingError:
            return "The session may have changed, but the answer could not be read. Please look at it again."
        default:
            return offlineMessage
        }
    }
}
