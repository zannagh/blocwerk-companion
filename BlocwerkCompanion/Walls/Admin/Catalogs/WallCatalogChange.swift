/// What to change of one of a wall's own styles or hold types; what is left out stays.
struct WallCatalogChange: Encodable, Sendable {
    var name: String?
    var hidden: Bool?
}
