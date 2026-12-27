import Foundation
import Observation

/// A visitor's gym: one read brings its name, its open sections and its map.
@MainActor
@Observable
final class VisitorGymModel {
    static let unavailable = "Gyms are not available right now."

    private(set) var gym: VisitorGym?
    private(set) var isMissing = false
    private(set) var error: String?
    /// Counts the loads, so the open section is read again with the gym.
    private(set) var loads = 0

    let gymId: UUID
    let map: GymMapModel
    let service: VisitorGymService
    private let api: VisitorGymAPI

    init(gymId: UUID, api: VisitorGymAPI) {
        self.gymId = gymId
        self.api = api
        let map = GymMapModel(gymId: gymId, service: VisitorGymService(api: api), isVisitor: true)
        self.map = map
        service = VisitorGymService(api: api) { map.take($0.standing, of: $0.id) }
    }

    /// An error keeps what is shown; a gym that is gone does not stay.
    func load() async {
        loads += 1
        do {
            let found = try await api.gym(gymId)
            (gym, isMissing, error) = (found, found == nil, nil)
            map.sections = found?.sections ?? []
            map.overview = found?.mapBoulders ?? []
            map.show(found?.map)
        } catch {
            if !Task.isCancelled {
                self.error = Self.unavailable
            }
        }
    }
}
