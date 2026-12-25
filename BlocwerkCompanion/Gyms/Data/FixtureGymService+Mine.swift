import Foundation

extension FixtureGymService {
    /// Only for the team, so that the other screenshots stay: the first sample gym and a hidden one.
    func mine() async throws -> [Gym]? {
        guard DebugLaunch.sectionRole == "team", let first = try await gyms(page: 0)?.gyms.first else {
            return nil
        }
        let hidden = Gym(
            id: UUID(uuidString: "6b1b0c2e-1111-4a6f-9c11-00000000a003")!, name: "Old Depot",
            address: "Lagerstraße 7, 81371 Munich", isHidden: true, myRole: "Moderator")
        return [first, hidden]
    }
}
