import Foundation

/// The wall setting "Panel that wins for linked holds" (`GET /api/v1/walls/{w}/linked-hold-winner`): where two linked
/// copies of a hold disagree, the chosen panel's value is kept; without a choice the centre panel wins.
struct LinkedHoldWinner: Codable, Hashable, Sendable {
    struct Cell: Codable, Hashable, Sendable {
        let col: Int
        let row: Int
    }

    /// A live panel to choose, numbered as the wall page names panels ("Panel 2/3").
    struct Panel: Codable, Hashable, Sendable {
        let col: Int
        let row: Int
        let number: Int

        var cell: Cell {
            Cell(col: col, row: row)
        }
    }

    let panels: [Panel]
    /// The chosen panel while it is still a live one; nil while the default wins.
    let chosen: Cell?
    let defaultPanel: Cell?
    /// A choice is stored, even one no live panel is at any more.
    let isStored: Bool

    enum CodingKeys: String, CodingKey {
        case panels, chosen, isStored
        case defaultPanel = "default"
    }

    func label(_ panel: Panel) -> String {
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

/// Body of `PUT /api/v1/walls/{w}/linked-hold-winner`; a nil panel goes back to the default.
struct LinkedHoldWinnerChoice: Encodable, Hashable, Sendable {
    let panel: LinkedHoldWinner.Cell?

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        // Sent as null, not left out: the instance reads a missing panel the same, but null says it on the wire.
        try container.encode(panel, forKey: .panel)
    }

    enum CodingKeys: String, CodingKey {
        case panel
    }
}
