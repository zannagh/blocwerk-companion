import Foundation

/// One hold of a link suggestion, where it is on its panel photo.
struct HoldLinkSuggestionSide: Codable, Hashable, Sendable {
    let holdId: UUID
    let panelId: UUID
    /// The panel's name for people ("Left panel").
    let panelName: String
    /// Centre across and down the photo, 0..1.
    let x: Double
    let y: Double
    /// Radius in photo widths.
    let radius: Double
    let color: String?
}
