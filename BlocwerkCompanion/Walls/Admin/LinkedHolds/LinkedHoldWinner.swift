import Foundation

/// The wall setting "Panel that wins for linked holds" (`GET /api/v1/walls/{w}/linked-hold-winner`): where two linked
/// copies of a hold disagree, the chosen panel's value is kept; without a choice the centre panel wins.
struct LinkedHoldWinner: Codable, Hashable, Sendable {
    let panels: [LinkedHoldPanel]
    /// The chosen panel while it is still a live one; nil while the default wins.
    let chosen: LinkedHoldCell?
    let defaultPanel: LinkedHoldCell?
    /// A choice is stored, even one no live panel is at any more.
    let isStored: Bool

    enum CodingKeys: String, CodingKey {
        case panels, chosen, isStored
        case defaultPanel = "default"
    }

    func label(_ panel: LinkedHoldPanel) -> String {
        "Panel \(panel.number)/\(panels.count)"
    }

    var defaultLabel: String {
        guard let panel = panels.first(where: { $0.cell == defaultPanel }) else {
            return "Default: the centre panel"
        }
        return "Default: the centre panel (\(label(panel)))"
    }

    /// The label of what wins now: the chosen panel, or the default.
    var currentLabel: String {
        panels.first { $0.cell == chosen }.map(label) ?? defaultLabel
    }
}
