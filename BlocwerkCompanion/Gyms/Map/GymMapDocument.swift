/// A gym's published map.
struct GymMapDocument: Codable, Equatable, Sendable {
    let floors: [GymMapFloor]
}
