import Foundation
import Observation

/// Which of the newer gym routes an instance turned out not to have. Said once by a 404, then remembered for the run: the
/// star is hidden and the map's filter is kept on this iPhone, without asking again.
@MainActor
@Observable
final class GymRouteSupport {
    static let shared = GymRouteSupport()

    private var missing: Set<String> = []

    func isOffered(_ route: GymOlderRoute, by service: any GymService) -> Bool {
        !missing.contains(key(route, service))
    }

    func noteMissing(_ route: GymOlderRoute, in service: any GymService) {
        missing.insert(key(route, service))
    }

    /// For tests: every instance is asked again.
    func reset() {
        missing = []
    }

    private func key(_ route: GymOlderRoute, _ service: any GymService) -> String {
        "\(service.cacheIdentity) \(route.rawValue)"
    }
}
