/// `GET /api/v1/gyms/{id}/map`: the published map, nil when the gym has none, and what hangs in its open sections.
struct GymMapResponse: Decodable, Equatable, Sendable {
    let map: GymMapDocument?
    let boulders: [GymMapBoulder]
}
