/// A wall's boulder styles or hold types, the built-in ones included.
struct WallCatalog: Decodable, Sendable {
    var entries: [WallCatalogEntry]
    /// How many more of its own the wall can have.
    var canAdd: Int
}
