import Foundation

/// One pre-selected hold of a revise: the hold on today's wall, its role, and whether it is only a guess.
struct RevisePrefillHold: Codable, Hashable, Sendable {
    let holdId: UUID
    let type: String
    let usage: String
    /// A position guess, or a hold whose lineage says it changed: the setter confirms or removes it.
    let guessed: Bool

    var role: HoldRole {
        HoldRole(
            kind: HoldKind.allCases.first { $0.rawValue.caseInsensitiveCompare(type) == .orderedSame } ?? .normal,
            usage: HoldUsage.allCases.first { $0.rawValue.caseInsensitiveCompare(usage) == .orderedSame } ?? .handAndFoot)
    }
}
