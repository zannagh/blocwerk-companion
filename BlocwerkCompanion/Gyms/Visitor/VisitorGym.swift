import Foundation

/// A gym as a signed-out visitor is told of it: an entry of the list has no sections and no map.
struct VisitorGym: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let address: String
    var sections: [GymSection]? = nil
    var map: GymMapDocument? = nil
}

extension VisitorGym {
    var asGym: Gym {
        Gym(id: id, name: name, address: address)
    }
}
