import Foundation

/// What kind of question a review item is (the server's `ReviewGroup`, sent camelCase). In the server's order, which is
/// the order of the group chips. A group this app does not know reads as `.other` and is still shown and answered.
enum ReviewGroup: String, Codable, CaseIterable, Sendable {
    case unsure
    case handPlaced
    case replaced
    case possiblyRemoved
    case conflicting3D
    case notFound
    case leftOut
    case newHold
    case moved
    case other

    init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = ReviewGroup(rawValue: Self.camel(raw)) ?? .other
    }

    /// The server sends camelCase; a PascalCase name (an older or differently configured server) reads the same.
    static func camel(_ raw: String) -> String {
        guard let first = raw.first else {
            return raw
        }
        return first.lowercased() + raw.dropFirst()
    }

    /// The chip order: the server's enum order, unknown groups last.
    var order: Int {
        Self.allCases.firstIndex(of: self) ?? Self.allCases.count
    }

    /// Whether "answer all as suggested" is offered (the server refuses it for holds not found again).
    var acceptsAll: Bool {
        self != .notFound && self != .other
    }
}
