import Foundation

extension APIGymService {
    func mine() async throws -> [Gym]? {
        let found: GymsResponse? = try await client.getOptional(GymPaths.mine)
        return found?.gyms
    }
}
