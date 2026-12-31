/// What an instance says when asked whether a wall shows its own version of a product.
enum OwnVersion: Sendable {
    case yes, no
    /// A 404: an instance without the route.
    case noRoute
    /// No answer this time.
    case unknown
}
