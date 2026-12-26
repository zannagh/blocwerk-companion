import Foundation

extension APIGymService {
    func map(of gymId: UUID) async throws -> GymMapResponse? {
        try await client.getOptional(GymPaths.map(gymId))
    }
}
