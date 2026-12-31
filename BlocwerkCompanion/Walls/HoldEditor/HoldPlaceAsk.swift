/// Whether the card may ask which hold of the set this is and how it is mounted.
enum HoldPlaceAsk: Equatable, Sendable {
    /// Nothing to ask: no product, or an instance that knows of neither.
    case none
    /// The wall's version of the product is on its way.
    case waiting
    case failed
    case ready(HoldProduct)
}
