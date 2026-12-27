import Foundation

/// A gym as a signed-out visitor is told of it: an entry of the list has no sections and no map.
struct VisitorGym: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let address: String
    var sections: [GymSection]? = nil
    var map: GymMapDocument? = nil
    /// The standing boulders of the whole floor, to draw as dots; empty from an older server.
    var mapBoulders: [GymMapBoulder] = []
}

extension VisitorGym {
    /// A field that an older server leaves out is empty.
    init(from decoder: any Decoder) throws {
        let from = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try from.decode(UUID.self, forKey: .id), name: try from.decode(String.self, forKey: .name),
            address: try from.decode(String.self, forKey: .address),
            sections: try from.decodeIfPresent([GymSection].self, forKey: .sections),
            map: try from.decodeIfPresent(GymMapDocument.self, forKey: .map),
            mapBoulders: try from.decodeIfPresent([GymMapBoulder].self, forKey: .mapBoulders) ?? [])
    }
}

extension VisitorGym {
    var asGym: Gym {
        Gym(id: id, name: name, address: address)
    }
}
