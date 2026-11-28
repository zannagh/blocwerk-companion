import Foundation

/// A hold's role in a boulder: its type and usage, as the boulders document names them.
struct HoldRole: Hashable, Sendable {
    enum Kind: String, CaseIterable, Sendable {
        case normal = "Normal"
        case start = "Start"
        case top = "Top"
    }

    enum Usage: String, CaseIterable, Sendable {
        case handAndFoot = "HandAndFoot"
        case handOnly = "HandOnly"
        case footOnly = "FootOnly"
    }

    let kind: Kind
    let usage: Usage

    init(kind: Kind, usage: Usage) {
        self.kind = kind
        self.usage = usage
    }

    /// Names match without case; an unknown one reads as a normal hand-and-foot hold, as the server parses them.
    init(_ hold: BouldersDocumentHold) {
        kind = Kind.allCases.first { $0.rawValue.caseInsensitiveCompare(hold.type) == .orderedSame } ?? .normal
        usage = Usage.allCases.first { $0.rawValue.caseInsensitiveCompare(hold.usage) == .orderedSame }
            ?? .handAndFoot
    }
}
