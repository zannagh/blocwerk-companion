import Foundation
import Observation

/// Where the people who run a gym set, move and take off the dates of its sections.
@MainActor
@Observable
final class SettingPlanModel {
    private(set) var plan: GymSettingPlan?
    private(set) var gymName = "Gym"
    /// The reader does not run a gym here, or the instance has no setting plan.
    private(set) var isMissing = false
    /// Why the plan could not be read.
    private(set) var readError: String?
    private(set) var error: String?
    private(set) var errorAt = SettingPlanPlace.gym
    private(set) var said: String?
    private(set) var isBusy = false
    private(set) var ticked: Set<UUID> = []
    /// The day picked for the ticked sections; none until somebody picks one.
    private(set) var severalDay: CalendarDay?
    /// The newest read; an older one that ends later changes nothing.
    @ObservationIgnored private var turn = 0
    /// The time zone the page shows; the gym's, else this iPhone's for whoever sets the first date to confirm.
    private(set) var zone: String
    @ObservationIgnored private var isZonePicked = false

    let gymId: UUID
    private let service: any GymService

    init(gymId: UUID, service: any GymService, deviceZone: String = TimeZone.current.identifier) {
        self.gymId = gymId
        self.service = service
        zone = deviceZone
    }

    var tickedNames: String {
        (plan?.sections ?? []).filter { ticked.contains($0.sectionId) }.map(\.name).joined(separator: ", ")
    }

    /// Says whether the plan was read.
    @discardableResult
    func load() async -> Bool {
        turn += 1
        let asked = turn
        do {
            let found = try await service.settingPlan(of: gymId)
            guard asked == turn else {
                return true
            }
            take(found)
            readError = nil
            if found?.runs == true, let gym = try? await service.gym(gymId) {
                gymName = gym.name
            }
            return true
        } catch {
            if !Task.isCancelled, asked == turn {
                readError = ActivityError.message(for: error, doing: "load the setting plan")
            }
            return false
        }
    }

    /// The day for several sections, while it is still ahead on the gym's clock.
    var dayForTicked: CalendarDay? {
        severalDay.flatMap { day in plan.flatMap { day > $0.today ? day : nil } }
    }

    func pick(severalDay day: CalendarDay) {
        severalDay = day
    }

    func pick(zone picked: String) {
        (zone, isZonePicked) = (picked, true)
    }

    func tick(_ id: UUID, _ on: Bool) {
        said = nil
        if on {
            ticked.insert(id)
        } else {
            ticked.remove(id)
        }
        if ticked.isEmpty {
            severalDay = nil
        }
    }

    /// Says whether it was done.
    @discardableResult
    func set(_ ids: [UUID], on day: CalendarDay, finishBy: ClockTime?, at place: SettingPlanPlace) async -> Bool {
        var dropped: [UUID] = []
        let done = await run(at: place, failed: "The date was not set") {
            let dates = ResetDates(
                sectionIds: ids, day: day, finishBy: finishBy, timeZone: try await zoneToSend())
            dropped = try await service.setResetDates(dates, in: gymId)
            isZonePicked = false
            return "\(SettingPlanWords.sections(ids.count)) set to \(SettingPlanWords.day(day))."
        }
        if done, !dropped.isEmpty {
            // A closed section is not in the plan, so it has no name to give.
            let names = (plan?.sections ?? []).filter { dropped.contains($0.sectionId) }.map(\.name).joined(separator: ", ")
            said = (said ?? "") + " With this time zone a date would be past, so it was taken off: "
                + "\(names.isEmpty ? "a closed section" : names). Pick a new day there."
        }
        return done
    }

    /// Nothing without a picked day.
    func setTicked() async {
        let ids = (plan?.sections ?? []).map(\.sectionId).filter { ticked.contains($0) }
        if let day = dayForTicked, !ids.isEmpty, await set(ids, on: day, finishBy: nil, at: .several) {
            (ticked, severalDay) = ([], nil)
        }
    }

    func clear(_ id: UUID) async {
        await run(at: .section(id), failed: "The date was not taken off") {
            try await service.clearResetDates(of: [id], in: gymId)
            return "The date is taken off."
        }
    }

    func saveUsualFinish(_ time: ClockTime) async {
        await run(at: .gym, failed: "The time was not saved") {
            try await service.setUsualFinish(time, in: gymId)
            return "Saved."
        }
    }

    static let readAgain = "No answer came from the instance. The plan was read again and shows what stands now."
    static let unknown = "No answer came, so the change may or may not have been made. Pull down to read the plan again."

    /// The zone goes along only when somebody chose one here, or the gym has none yet: an older page never puts one back.
    private func zoneToSend() async throws -> String? {
        if isZonePicked {
            return zone
        }
        return try await service.settingPlan(of: gymId)?.timeZoneId == nil ? zone : nil
    }

    private func take(_ found: GymSettingPlan?) {
        plan = found?.runs == true ? found : nil
        isMissing = plan == nil
        ticked.formIntersection(plan?.sections.map(\.sectionId) ?? [])
        if !isZonePicked, let saved = plan?.timeZoneId {
            zone = saved
        }
    }

    @discardableResult
    private func run(at place: SettingPlanPlace, failed: String, _ change: () async throws -> String) async -> Bool {
        guard !isBusy else {
            return false
        }
        (isBusy, error, said, errorAt) = (true, nil, nil, place)
        defer { isBusy = false }
        do {
            said = try await change()
            await load()
            return true
        } catch {
            if APIError.isRefusal(error) {
                self.error = SectionChangeError.message(for: error, failed: failed)
            } else {
                // The instance may have done it all the same: what stands is read, never guessed.
                self.error = await load() ? Self.readAgain : Self.unknown
            }
            return false
        }
    }
}
