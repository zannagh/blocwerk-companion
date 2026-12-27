import Foundation

/// The stars and the map's filter of the sample gyms: kept while the app runs, or an older instance that has neither.
extension FixtureGymService {
    func setFavourite(_ favourite: Bool, of gymId: UUID) async throws {
        guard !FixtureGymKept.shared.isOlder else {
            throw APIError.status(404)
        }
        FixtureGymKept.shared.star(gymId, favourite)
    }

    func mapFilter(of gymId: UUID) async throws -> GymFilterMemory? {
        guard !FixtureGymKept.shared.isOlder else {
            throw APIError.status(404)
        }
        return FixtureGymKept.shared.filter(of: gymId)
    }

    func keepMapFilter(_ memory: GymFilterMemory?, of gymId: UUID) async throws {
        guard !FixtureGymKept.shared.isOlder else {
            throw APIError.status(404)
        }
        FixtureGymKept.shared.keep(memory, of: gymId)
    }
}
