import Foundation

/// `GET /api/v1/walls/{w}/generations/{g}/panels`: the wall's panels as they were at a generation, each cell's newest
/// promoted photo at or below it.
struct GenerationPanels: Codable, Equatable, Sendable {
    let generation: Int
    let panels: [WallDocumentPanel]
}
