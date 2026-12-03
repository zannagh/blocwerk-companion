import Foundation

/// The photo for one panel; nil keeps its old photo.
struct PanelChoice: Codable, Hashable, Sendable {
    let col: Int
    let row: Int
    let photoId: UUID?

    var cell: PanelCell { PanelCell(col: col, row: row) }

    /// A nil photo is sent as `null`: a panel left out would get the photo the instance picked itself.
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(col, forKey: .col)
        try container.encode(row, forKey: .row)
        try container.encode(photoId, forKey: .photoId)
    }
}
