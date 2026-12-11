import Foundation

/// One suggestion of `GET /api/v1/walls/{w}/hold-link-suggestions`: two holds of two panel photos on the same spot of the
/// 3D model that are not linked.
struct HoldLinkSuggestion: Codable, Hashable, Sendable {
    /// One hold of the suggestion, where it is on its panel photo.
    struct Side: Codable, Hashable, Sendable {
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

    let a: Side
    let b: Side
    /// How far apart the two sit on the 3D model, in millimetres.
    let distanceMm: Double

    /// "Less than 1 cm", else whole centimetres, as the web words it.
    var apart: String {
        distanceMm < 10 ? "Less than 1 cm" : "\(Int((distanceMm / 10).rounded())) cm"
    }

    /// "Left panel and right panel", as the web words the pair.
    var panels: String {
        "\(a.panelName) and \(b.panelName.lowercased())"
    }
}

/// The answer of the suggestion routes: the suggestions still pending, closest first.
struct HoldLinkSuggestions: Codable, Hashable, Sendable {
    let suggestions: [HoldLinkSuggestion]
}
