/// What a product costs in one region, for the whole set where it is one.
struct HoldProductPrice: Codable, Hashable, Sendable {
    /// `Eu`, `Switzerland`, `UnitedKingdom` or `Usa`.
    let region: String
    let amount: Double
    let currency: String
}
