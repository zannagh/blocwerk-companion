import Foundation

extension FixtureGymService {
    func climbedIn(limit: Int) async throws -> [Gym]? {
        let listed = try await gyms(page: 0)?.gyms ?? []
        return Array(listed.prefix(limit))
    }
}
