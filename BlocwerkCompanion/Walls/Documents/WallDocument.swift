import Foundation

/// The `wall` document: what a wall view draws before any hold or boulder.
struct WallDocument: Codable, Hashable, Sendable {
    let v: Int
    let wallId: UUID
    let name: String
    let description: String?
    let angle: Int
    let generation: Int
    /// The single-image wall photo (the origin panel's fallback), or nil.
    let photoSha: String?
    /// The live panels (the newest with a photo per cell), by row then column.
    let panels: [WallDocumentPanel]
    /// Update mode; absent from an older server's document.
    var underMaintenance: Bool?
    /// The admin who turned update mode on, only while it is on: the one person who still sees the wall.
    var maintenanceByUserId: UUID?
    /// The wall's segments in its order. Optional so a document without the list still reads.
    var segments: [WallDocumentSegment]?
    /// The wall allows grades in between ("6B+/6C"); absent means no.
    var inBetweenGrades: Bool?
}

extension WallDocument {
    /// As the synthesized decoding, but for the segments: they only add a line to the wall page, so a segment the app
    /// cannot read is left out, and a list it cannot read reads as none, instead of failing the whole wall.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        v = try container.decode(Int.self, forKey: .v)
        wallId = try container.decode(UUID.self, forKey: .wallId)
        name = try container.decode(String.self, forKey: .name)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        angle = try container.decode(Int.self, forKey: .angle)
        generation = try container.decode(Int.self, forKey: .generation)
        photoSha = try container.decodeIfPresent(String.self, forKey: .photoSha)
        panels = try container.decode([WallDocumentPanel].self, forKey: .panels)
        underMaintenance = try container.decodeIfPresent(Bool.self, forKey: .underMaintenance)
        maintenanceByUserId = try container.decodeIfPresent(UUID.self, forKey: .maintenanceByUserId)
        let listed = try? container.decodeIfPresent([LenientDocumentItem<WallDocumentSegment>].self, forKey: .segments)
        segments = listed?.compactMap(\.value)
        inBetweenGrades = try container.decodeIfPresent(Bool.self, forKey: .inBetweenGrades)
    }
}
