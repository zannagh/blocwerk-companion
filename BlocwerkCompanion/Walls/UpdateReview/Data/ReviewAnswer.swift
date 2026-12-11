import Foundation

/// An answer to a review item (the server's `ReviewAnswer`, sent camelCase). `undo` takes a person's answer back.
/// An answer this app does not know reads as `.other`: it is shown by name and never sent.
enum ReviewAnswer: Codable, Hashable, Sendable {
    case undo
    case keep
    case remove
    case notSame
    case stillThere
    case gone
    case keepNew
    case notAHold
    case leaveOut
    case addAsHold
    case moved
    case sameHold
    case dismiss
    case other(String)

    private static let known: [String: ReviewAnswer] = [
        "undo": .undo, "keep": .keep, "remove": .remove, "notSame": .notSame, "stillThere": .stillThere, "gone": .gone,
        "keepNew": .keepNew, "notAHold": .notAHold, "leaveOut": .leaveOut, "addAsHold": .addAsHold, "moved": .moved,
        "sameHold": .sameHold, "dismiss": .dismiss,
    ]

    init(name: String) {
        self = Self.known[ReviewGroup.camel(name)] ?? .other(name)
    }

    /// The name the server reads.
    var name: String {
        if case .other(let raw) = self {
            return raw
        }
        return Self.known.first { $0.value == self }?.key ?? ""
    }

    /// Whether the app may send it.
    var isSendable: Bool {
        if case .other = self {
            return false
        }
        return true
    }

    init(from decoder: any Decoder) throws {
        self.init(name: try decoder.singleValueContainer().decode(String.self))
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(name)
    }
}
