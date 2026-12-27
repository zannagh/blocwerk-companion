import Foundation
import Observation

/// "Log a past session": the day and length, where one climbed, then the gym or the home wall, which the instance
/// opens for logging. An instance without that (404) takes today's single form, with the times as they were.
@MainActor
@Observable
final class PastFlowModel {
    private(set) var step: PastStep
    /// The form that holds the times, and today's way (grades only, or an older instance) once it adds the session.
    private(set) var model: PastSessionModel
    private(set) var walls: [MeWall] = []
    /// The session the instance opened for logging; the sheet closes with it.
    private(set) var opened: ClimbingSession?
    private(set) var isBusy = false
    private(set) var error: String?

    /// The gym whose page this was started from: nothing to ask about the place.
    let gymId: UUID?
    /// The times came from an activity that is ticked afterwards: the flow begins at the place, with no step for them.
    let startsAtPlace: Bool
    let service: any ActivityService
    private let pick: String?
    private let queue: MarkQueue?
    private let gyms: (any GymService)?
    private let timeZone: TimeZone
    private let now: () -> Date
    /// The last try, kept for its key: the same times and place are one session, whatever came back.
    @ObservationIgnored private var tried: PastOpenRequest?

    init(
        service: any ActivityService, gymId: UUID? = nil, pick: String? = nil, queue: MarkQueue? = nil,
        gyms: (any GymService)? = nil, timeZone: TimeZone = .current, now: @escaping () -> Date = { .now },
        times: (start: Date, minutes: Int)? = nil
    ) {
        self.service = service
        self.gymId = gymId
        self.pick = pick
        self.queue = queue
        self.gyms = gyms
        self.timeZone = timeZone
        self.now = now
        let form = PastSessionModel(
            service: service, gymId: gymId, pick: pick, queue: queue, gyms: gyms, timeZone: timeZone, now: now)
        startsAtPlace = times != nil
        if let times {
            form.prefill(start: times.start, minutes: times.minutes)
        }
        model = form
        step = PastOpenSupport.isOlder(service) ? .classic : startsAtPlace ? .place : .times
    }

    /// Step 1's "Next": from a gym's page the gym is known and it opens; else it asks where.
    func next() async {
        guard model.validTimes() != nil else {
            return
        }
        if let gymId {
            await open(.gym(gymId))
        } else {
            error = nil
            step = .place
        }
    }

    func back() {
        error = nil
        switch step {
        case .place: step = startsAtPlace ? .place : .times
        case .gym, .wall: step = .place
        case .times, .classic: break
        }
    }

    func choose(_ choice: PastChoice) async {
        error = nil
        switch choice {
        case .gym:
            step = .gym
        case .home:
            await chooseWall()
        case .gradesOnly:
            // Today's way: saved at once, never left open.
            await model.add()
            error = model.error
        }
    }

    /// The home wall; with one wall there is nothing to pick.
    private func chooseWall() async {
        guard !isBusy else {
            return
        }
        isBusy = true
        do {
            walls = try await service.walls()
        } catch {
            self.error = ActivityError.message(for: error, doing: "load your walls")
            isBusy = false
            return
        }
        // Not busy while it opens: that has its own turn.
        isBusy = false
        switch walls.count {
        case 0: error = "You have no home wall yet."
        case 1: await open(.wall(walls[0].id))
        default: step = .wall
        }
    }

    func open(_ place: PastPlace) async {
        guard let minutes = model.validTimes(), !isBusy else {
            return
        }
        let request = retry(of: PastOpenRequest(start: model.start, minutes: minutes, place: place, timeZone: timeZone))
        isBusy = true
        error = nil
        defer { isBusy = false }
        do {
            opened = try await service.openPastSession(request)
            tried = nil
        } catch APIError.status(404) {
            PastOpenSupport.markOlder(service)
            fallBack(from: place)
        } catch {
            self.error = Self.message(for: error)
        }
    }

    private func retry(of request: PastOpenRequest) -> PastOpenRequest {
        if let tried, tried.startedAt == request.startedAt, tried.minutes == request.minutes,
            tried.place == request.place {
            return tried
        }
        tried = request
        return request
    }

    /// An older instance: today's form, with the gym when one was picked and the times kept. A home wall is not there.
    private func fallBack(from place: PastPlace) {
        var gym: UUID?
        if case .gym(let id) = place {
            gym = id
        } else {
            error = "This instance cannot log a past session on a home wall yet."
        }
        let older = model
        model = PastSessionModel(
            service: service, gymId: gym, pick: pick, queue: queue, gyms: gyms, timeZone: timeZone, now: now)
        model.take(timesOf: older)
        step = .classic
    }

    private static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message):
            return "The session was not opened. \(message)"
        case APIError.rateLimited:
            return "The session was not opened: too many requests. Wait a moment and try again."
        case is APIError:
            return "The session was not opened: the instance refused it."
        default:
            if GradeLogError.mayHaveArrived(error, before: false) {
                return "No answer came, so the session may not be opened. Please try again: it won't be opened twice."
            }
            return "The session was not opened. Check your connection and try again."
        }
    }
}
