import Foundation

extension APIGymService {
    func climbedIn(limit: Int) async throws -> [Gym]? {
        let found: GymsResponse? = try await client.getOptional(GymPaths.climbedIn(limit: limit))
        return found?.gyms
    }
}
