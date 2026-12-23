import Foundation

/// Where the gyms are read: the active instance (`APIGymService`), or samples for screenshots (`FixtureGymService`).
protocol GymService: Sendable {
    /// What a screen reloads on when it changes (the instance).
    var cacheIdentity: String { get }

    /// Nil from an instance without gyms.
    func gyms(page: Int) async throws -> GymsResponse?
    /// The gyms whose name has `name` (two characters or more) in it and whose address has `town`.
    func search(name: String, town: String) async throws -> [Gym]
    /// Nil for a gym that is not there, or hidden from this reader.
    func gym(_ id: UUID) async throws -> Gym?
    func walls(of gymId: UUID) async throws -> [GymWall]
    /// The gym's open sections, by name; nil from an instance without them.
    func sections(of gymId: UUID) async throws -> [GymSection]?
    /// The boulders there now, or those that stood there before; nil for a section that is not there.
    func boulders(of sectionId: UUID, in gymId: UUID, archived: Bool) async throws -> SectionBoulders?
    /// The reader's newest climbs there.
    func climbs(in gymId: UUID) async throws -> [GymClimb]
}
