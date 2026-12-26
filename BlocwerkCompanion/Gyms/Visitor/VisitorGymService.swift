import Foundation

/// The visitor's routes in the shape of the account's service, so that the section's list, the boulder's head and the
/// map are used as they are.
struct VisitorGymService: GymService {
    let api: VisitorGymAPI
    /// Told of each section read: the map takes its dots from it.
    var didRead: (@MainActor @Sendable (VisitorGymSection) -> Void)?

    /// Never the account's, which remembers what its instance answers for.
    var cacheIdentity: String {
        "visitor \(api.instance.absoluteString)"
    }

    func gyms(page: Int) async throws -> GymsResponse? {
        try await api.gyms(page: page).map { GymsResponse(gyms: $0.gyms.map(\.asGym), nextPage: $0.nextPage) }
    }

    func gym(_ id: UUID) async throws -> Gym? {
        try await api.gym(id)?.asGym
    }

    func sections(of gymId: UUID) async throws -> [GymSection]? {
        try await api.gym(gymId)?.sections
    }

    /// Without boulders: a visitor gets those of one section at a time.
    func map(of gymId: UUID) async throws -> GymMapResponse? {
        try await api.gym(gymId).map { GymMapResponse(map: $0.map, boulders: []) }
    }

    func boulders(of sectionId: UUID, in gymId: UUID, archived: Bool) async throws -> SectionBoulders? {
        guard !archived, let section = try await api.section(sectionId, in: gymId) else {
            return nil
        }
        await didRead?(section)
        return section.listed
    }

    func boulder(_ id: UUID, in gymId: UUID) async throws -> SectionBoulderDetail? {
        try await api.boulder(id, in: gymId)?.detail
    }
}
