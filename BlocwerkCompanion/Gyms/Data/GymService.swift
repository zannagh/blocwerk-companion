import Foundation

/// Where the gyms are read: the active instance (`APIGymService`), or samples for screenshots (`FixtureGymService`).
protocol GymService: SectionBoulderWriting, SectionManaging, SettingPlanning, GymSuggesting, GymAdding, GymTeaming,
    GymInviting, GymReporting, GymBarring {
    /// What a screen reloads on when it changes (the instance).
    var cacheIdentity: String { get }

    /// Nil from an instance without gyms.
    func gyms(page: Int) async throws -> GymsResponse?
    /// The gyms whose name has `name` (two characters or more) in it and whose address has `town`.
    func search(name: String, town: String) async throws -> [Gym]
    /// The gyms the reader climbs in, the latest first; nil from an instance without the route.
    func climbedIn(limit: Int) async throws -> [Gym]?
    /// The gyms whose team the reader is on, hidden ones too, by name; nil from an instance without the route.
    func mine() async throws -> [Gym]?
    /// Nil for a gym that is not there, or hidden from this reader.
    func gym(_ id: UUID) async throws -> Gym?
    func walls(of gymId: UUID) async throws -> [GymWall]
    /// The gym's open sections, by name; nil from an instance without them.
    func sections(of gymId: UUID) async throws -> [GymSection]?
    /// The published map and its boulders; nil from an instance without maps.
    func map(of gymId: UUID) async throws -> GymMapResponse?
    /// The boulders that hung there on `day`; nil from an instance without the route, or for a gym that is hidden.
    func day(_ day: CalendarDay, of gymId: UUID) async throws -> GymDay?
    /// The boulders there now, or those that stood there before; nil for a section that is not there.
    func boulders(of sectionId: UUID, in gymId: UUID, archived: Bool) async throws -> SectionBoulders?
    /// The disputed grades of the section's boulders, archived ones too; nil from an instance without the route.
    func gradeDisputes(of sectionId: UUID, in gymId: UUID) async throws -> [GradeDispute]?
    /// One boulder of a section; nil when it is gone or hidden, or from an instance without the route.
    func boulder(_ id: UUID, in gymId: UUID) async throws -> SectionBoulderDetail?
    /// Its comments, newest first; nil when the instance has none to give.
    func comments(on boulderId: UUID, in gymId: UUID) async throws -> [CommentsDocumentComment]?
    /// The reader's newest climbs there.
    func climbs(in gymId: UUID) async throws -> [GymClimb]
    /// Stars the gym for the reader, or takes the star back. An instance without stars answers 404 (`APIError.status`); a
    /// refusal with a sentence of its own (a tablet, a gym that is not there) is `APIError.rejected`.
    func setFavourite(_ favourite: Bool, of gymId: UUID) async throws
    /// The filter left on the gym's map; nil when none is kept. 404 from an instance without the route.
    func mapFilter(of gymId: UUID) async throws -> GymFilterMemory?
    /// Replaces the kept filter; nil forgets it.
    func keepMapFilter(_ memory: GymFilterMemory?, of gymId: UUID) async throws
}

extension GymService {
    func day(_ day: CalendarDay, of gymId: UUID) async throws -> GymDay? { nil }
    func setFavourite(_ favourite: Bool, of gymId: UUID) async throws { throw APIError.status(404) }
    func mapFilter(of gymId: UUID) async throws -> GymFilterMemory? { throw APIError.status(404) }
    func keepMapFilter(_ memory: GymFilterMemory?, of gymId: UUID) async throws { throw APIError.status(404) }
    func hide(_ choice: SectionStyleChoice, on boulderId: UUID, in gymId: UUID) async throws -> SectionHiddenAnswer {
        throw APIError.status(404)
    }
    func settingPlan(of gymId: UUID) async throws -> GymSettingPlan? { nil }
    func setResetDates(_ dates: ResetDates, in gymId: UUID) async throws -> [UUID] { throw APIError.status(404) }
    func clearResetDates(of sectionIds: [UUID], in gymId: UUID) async throws { throw APIError.status(404) }
    func setUsualFinish(_ time: ClockTime?, in gymId: UUID) async throws { throw APIError.status(404) }
}
