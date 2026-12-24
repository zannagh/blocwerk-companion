import Foundation

/// The gyms of one instance, read with the device key.
struct APIGymService: GymService {
    let client: APIClient

    var cacheIdentity: String {
        WallCaches.partition(for: client.baseURL)
    }

    func gyms(page: Int) async throws -> GymsResponse? {
        try await client.getOptional(GymPaths.list(page: page))
    }

    func search(name: String, town: String) async throws -> [Gym] {
        try await client.getDocument(GymPaths.search(name: name, town: town))
    }

    func gym(_ id: UUID) async throws -> Gym? {
        try await client.getOptional(GymPaths.gym(id))
    }

    func walls(of gymId: UUID) async throws -> [GymWall] {
        try await client.getDocument(GymPaths.walls(gymId))
    }

    func sections(of gymId: UUID) async throws -> [GymSection]? {
        try await client.getOptional(GymPaths.sections(gymId))
    }

    func boulders(of sectionId: UUID, in gymId: UUID, archived: Bool) async throws -> SectionBoulders? {
        try await client.getOptional(GymPaths.boulders(of: sectionId, in: gymId, archived: archived))
    }

    func gradeDisputes(of sectionId: UUID, in gymId: UUID) async throws -> [GradeDispute]? {
        let found: GradeDisputes? = try await client.getOptional(GymPaths.gradeDisputes(of: sectionId, in: gymId))
        return found?.disputes
    }

    func boulder(_ id: UUID, in gymId: UUID) async throws -> SectionBoulderDetail? {
        try await client.getOptional(GymPaths.boulder(id, in: gymId))
    }

    func comments(on boulderId: UUID, in gymId: UUID) async throws -> [CommentsDocumentComment]? {
        let found: SectionComments? = try await client.getOptional(GymPaths.comments(on: boulderId, in: gymId))
        return found?.comments
    }

    func climbs(in gymId: UUID) async throws -> [GymClimb] {
        try await client.getDocument(GymPaths.climbs(gymId), as: GymClimbsResponse.self).ascents
    }
}
