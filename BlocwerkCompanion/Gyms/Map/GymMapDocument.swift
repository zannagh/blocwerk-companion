/// A gym's published map.
struct GymMapDocument: Decodable, Equatable, Sendable {
    let floors: [GymMapFloor]
}
