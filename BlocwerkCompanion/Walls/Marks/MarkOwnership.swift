import Foundation

/// Whose a queued write is, seen by the account signed in now.
enum MarkOwnership: Sendable {
    /// Sent and shown.
    case mine
    /// Another account's, or not known to be the reader's yet: kept, neither sent nor shown.
    case someoneElses
    /// Made under an earlier sign-in that was never named: kept until the reader says whether it is theirs.
    case unclear
}
