import Foundation

/// One suggestion of `GET /api/v1/walls/{w}/hold-link-suggestions`: two holds of two panel photos on the same spot of the
/// 3D model that are not linked.
struct HoldLinkSuggestion: Codable, Hashable, Sendable {
    let a: HoldLinkSuggestionSide
    let b: HoldLinkSuggestionSide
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
