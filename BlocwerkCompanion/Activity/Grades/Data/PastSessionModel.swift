import Foundation
import Observation

/// A session added afterwards: when it began and how long it was, then its climbs by grade.
@MainActor
@Observable
final class PastSessionModel {
    static let lengths = [60, 90, 120, 180]
    /// What the instance takes.
    static let allowed = 10...720
    /// How far ahead of the instance's clock the end may be.
    private static let slack: TimeInterval = 300

    private(set) var start: Date
    /// One of `lengths`, or what was typed; nil while that is no number.
    private(set) var minutes: Int? = 90
    private(set) var isTyped = false
    private(set) var isAdding = false
    private(set) var error: String?
    /// The session once the instance has it, and the pad for its climbs.
    private(set) var added: SessionFinish?
    private(set) var pad: GradeLogModel?
    /// The boulders to tick off; nil in no place.
    let boulders: PastBouldersModel?
    let timeZone: TimeZone

    /// Until a start is picked the session ended just now, whatever its length. A start the instance may have counts as
    /// picked: moved on with the clock, the same length would be another session.
    @ObservationIgnored private var isStartPicked = false
    /// The sessions that were not added, one for each start, length and set of boulders.
    @ObservationIgnored private var unsaved: [UnsavedPastSession] = []
    private let service: any ActivityService
    private let gymId: UUID?
    /// The grade tapped before the session was asked for, as the pad labels it; it is picked once the session is there.
    private let pick: String?
    private let now: () -> Date
    private let queue: MarkQueue?

    init(
        service: any ActivityService, gymId: UUID? = nil, pick: String? = nil, queue: MarkQueue? = nil,
        gyms: (any GymService)? = nil, timeZone: TimeZone = .current, now: @escaping () -> Date = { .now }
    ) {
        boulders = gymId.flatMap { id in gyms.map { PastBouldersModel(gymId: id, service: $0) } }
        self.timeZone = timeZone
        self.queue = queue
        self.service = service
        self.gymId = gymId
        self.pick = pick
        self.now = now
        start = now()
        endNow()
    }

    /// The day of the start, on the phone's calendar.
    var day: CalendarDay {
        CalendarDay.today(now: start, in: timeZone)
    }

    var picks: PastPicks {
        boulders?.picks ?? PastPicks()
    }

    func pick(start: Date) {
        self.start = start
        isStartPicked = true
    }

    /// The times of an activity that is ticked afterwards: its start as it was, its length kept within what is allowed.
    func prefill(start: Date, minutes: Int) {
        pick(start: start)
        let length = min(max(minutes, Self.allowed.lowerBound), Self.allowed.upperBound)
        if Self.lengths.contains(length) {
            pick(length: length)
        } else {
            typeLength()
            type(length: String(length))
        }
    }

    func pick(length: Int) {
        isTyped = false
        take(length)
    }

    /// "Other": the length is typed, beginning with the one picked before.
    func typeLength() {
        isTyped = true
    }

    func type(length: String) {
        take(Int(length.trimmingCharacters(in: .whitespaces)))
    }

    /// The length when the instance takes these times; else nil, with the reason in `error`.
    func validTimes() -> Int? {
        error = nil
        guard let minutes, Self.allowed.contains(minutes) else {
            error = "A session lasts between 10 minutes and 12 hours."
            return nil
        }
        guard start.addingTimeInterval(Double(minutes) * 60) <= now().addingTimeInterval(Self.slack) else {
            error = "This session would end in the future. Please check the start and the length."
            return nil
        }
        return minutes
    }

    /// The times of another form, as they stand: a picked start stays, one that follows the clock does too.
    func take(timesOf other: PastSessionModel) {
        if other.isTyped {
            typeLength()
            type(length: other.minutes.map(String.init) ?? "")
        } else if let length = other.minutes {
            pick(length: length)
        }
        pick(start: other.start)
    }

    func add() async {
        guard !isAdding, added == nil, boulders?.isHolding != true else {
            return
        }
        guard let minutes = validTimes() else {
            return
        }
        var session = unsavedSession(minutes: minutes)
        isAdding = true
        defer { isAdding = false }
        do {
            let done = try await service.addPastSession(session.request)
            let pad = GradeLogModel(service: service, gymId: gymId, sessionId: done.session.id, queue: queue)
            if let pick {
                pad.pick(pick)
            }
            self.pad = pad
            added = done
        } catch {
            session.mayHaveArrived = GradeLogError.mayHaveArrived(error, before: session.mayHaveArrived)
            unsaved.append(session)
            isStartPicked = isStartPicked || session.mayHaveArrived
            self.error = Self.message(
                for: error, mayHaveArrived: session.mayHaveArrived, hasBoulders: boulders?.isOffered == true)
        }
    }

    /// The same start, length and boulders are the same try, with its key.
    private func unsavedSession(minutes: Int) -> UnsavedPastSession {
        let request = PastSessionRequest(
            start: start, minutes: minutes, gymId: gymId, boulders: picks.request, timeZone: timeZone)
        let index = unsaved.firstIndex {
            $0.request.startedAt == request.startedAt && $0.request.minutes == request.minutes
                && $0.request.boulders == request.boulders
        }
        return index.map { unsaved.remove(at: $0) } ?? UnsavedPastSession(request: request)
    }

    /// The session for "Save to Health", which takes it as ended on this iPhone. Only once its climbs are in: a session
    /// long over is written at the next look, with the energy of what was logged by then.
    var ended: HealthEndedSession? {
        guard let session = added?.session, let end = session.endedAt else {
            return nil
        }
        return HealthEndedSession(start: session.startedAt, end: end, activity: added?.activity?.id,
            logged: pad.map { $0.climbs.count + picks.count })
    }

    private func take(_ length: Int?) {
        minutes = length
        endNow()
    }

    private func endNow() {
        guard !isStartPicked, let minutes, Self.allowed.contains(minutes) else {
            return
        }
        let begin = now().addingTimeInterval(Double(-minutes) * 60).timeIntervalSinceReferenceDate
        start = Date(timeIntervalSinceReferenceDate: (begin / 60).rounded(.down) * 60)
    }

    private static func message(for error: any Error, mayHaveArrived: Bool, hasBoulders: Bool) -> String {
        if mayHaveArrived {
            let same = hasBoulders ? "times and boulders" : "times"
            return "No answer came, so the session may not be added. Please try again with the same \(same): it won't be added twice."
        }
        switch error {
        case APIError.rejected(let message):
            return "The session was not added. \(message)"
        case APIError.rateLimited:
            return "The session was not added: too many requests. Wait a moment and try again."
        case is APIError:
            return "The session was not added: the instance refused it."
        default:
            return "The session was not added. Check your connection and try again."
        }
    }
}
