/// What the last wall update did to a hold, as the instance says it.
struct PanelHoldChange: Decodable, Equatable, Sendable {
    /// In the order of the chips.
    enum Kind: String, CaseIterable, Sendable {
        case new = "New"
        case moved = "Moved"
        case changed = "Changed"
        case notFound = "NotFound"
    }

    static let newText = "New since the last update"

    /// Nil for a kind this version does not know: the hold is then shown like any other.
    let kind: Kind?
    /// One line, for example "Moved 6 cm".
    let text: String

    init(kind: Kind?, text: String) {
        self.kind = kind
        self.text = text
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        kind = Kind(rawValue: try values.decode(String.self, forKey: .kind))
        text = try values.decode(String.self, forKey: .text)
    }

    private enum CodingKeys: String, CodingKey {
        case kind, text
    }
}
