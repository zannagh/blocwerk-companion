/// One boulder style or hold type of a wall.
struct WallCatalogEntry: Decodable, Sendable, Identifiable {
    let flag: Int
    var name: String
    var hidden: Bool
    /// Added by the wall: the only kind that can be renamed or hidden.
    let own: Bool

    var id: Int { flag }
}
