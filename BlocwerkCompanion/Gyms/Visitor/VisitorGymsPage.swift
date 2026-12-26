/// One page of the visitor's gyms, by name.
struct VisitorGymsPage: Codable, Equatable, Sendable {
    let gyms: [VisitorGym]
    /// Nil on the last page.
    let nextPage: Int?
}
