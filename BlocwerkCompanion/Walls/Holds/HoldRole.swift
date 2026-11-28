import Foundation

/// A hold's role in a boulder: its type and usage, as the boulders document names them.
struct HoldRole: Hashable, Sendable {
    let kind: HoldKind
    let usage: HoldUsage

    init(kind: HoldKind, usage: HoldUsage) {
        self.kind = kind
        self.usage = usage
    }

    /// Names match without case; an unknown one reads as a normal hand-and-foot hold, as the server parses them.
    init(_ hold: BouldersDocumentHold) {
        kind = HoldKind.allCases.first { $0.rawValue.caseInsensitiveCompare(hold.type) == .orderedSame } ?? .normal
        usage = HoldUsage.allCases.first { $0.rawValue.caseInsensitiveCompare(hold.usage) == .orderedSame }
            ?? .handAndFoot
    }
}
