import Foundation
import Observation

/// The sheet "When was this send?": one pick of a day and time, one PUT. A refusal stays as one line under the buttons.
/// Nothing is queued: a move that cannot be sent says so and the climb stays where it was.
@MainActor
@Observable
final class MoveClimbModel {
    static let goneMessage = "This climb is not there any more."
    static let notFound = "Climb not found."
    static let offlineMessage = "No connection, so the climb was not moved. Please try again."
    static let olderMessage = "This instance cannot change the day of a climb yet."

    /// From 2000 on, as the instance takes it.
    nonisolated static let earliest = Date(timeIntervalSince1970: 946_684_800)

    var picked: Date
    private(set) var isBusy = false
    private(set) var error: String?
    /// The instance no longer has the climb: the list is read again.
    private(set) var isGone = false

    let target: ClimbMoveTarget
    let zone: TimeZone
    private let service: any ActivityService
    private let now: () -> Date

    init(
        target: ClimbMoveTarget, service: any ActivityService, zone: TimeZone, now: @escaping () -> Date = { .now }
    ) {
        self.target = target
        self.service = service
        self.zone = zone
        self.now = now
        picked = Self.minute(of: now())
    }

    /// The latest time the picker offers.
    var latest: Date { Self.minute(of: now()) }

    /// What is sent: the picked clock time in the profile's zone, to the minute.
    var request: ClimbMoveRequest {
        ClimbMoveRequest(
            at: PastSessionRequest.instant(Self.minute(of: picked), in: zone), timeIsWallClock: target.kind.timeIsWallClock)
    }

    /// Nil when it was refused or not sent; `error` says why.
    func move() async -> ClimbMove? {
        guard !isBusy else {
            return nil
        }
        isBusy = true
        error = nil
        defer { isBusy = false }
        do {
            return try await service.moveClimb(target.kind, id: target.id, to: request)
        } catch {
            take(error)
            return nil
        }
    }

    /// Sends the old time back; the toast says how it went.
    static func moveBack(_ move: ClimbMove, of target: ClimbMoveTarget, using service: any ActivityService) async -> String {
        do {
            _ = try await service.moveClimb(target.kind, id: target.id, to: move.undo)
            return "Moved back."
        } catch {
            return line(for: error, service: service).text
        }
    }

    private func take(_ failure: any Error) {
        let said = Self.line(for: failure, service: service)
        error = said.text
        isGone = said.isGone
    }

    private static func line(for error: any Error, service: any ActivityService) -> (text: String, isGone: Bool) {
        switch error {
        case APIError.rejected(let message) where message == notFound:
            return (goneMessage, true)
        case APIError.rejected(let message):
            return (message, false)
        case APIError.rateLimited, APIError.status(429):
            // `worded` reads a 429 as a plain status when it has no sentence of its own.
            return ("The climb was not moved: too many requests. Wait a moment and try again.", false)
        case is APIError:
            if ClimbMoveSupport.isOlderServer(error) {
                ClimbMoveSupport.shared.markOlder(service)
                return (olderMessage, false)
            }
            return ("The climb was not moved: the instance refused it.", false)
        case is DecodingError:
            return ("The climb may have moved, but the answer could not be read. Please look at your climbs.", false)
        default:
            return (offlineMessage, false)
        }
    }

    private static func minute(of date: Date) -> Date {
        Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 60).rounded(.down) * 60)
    }
}
