import Foundation

/// How the instance answered a mark write.
enum MarkOutcome: Equatable, Sendable {
    /// Stored now, or by an earlier replay of the same request.
    case applied
    /// Stored, but not quite as sent: the instance's sentence for the setter.
    case noted(String)
    /// Refused for good (a bad body, not the reader's wall, a boulder that is gone): the queue drops it and says why.
    case permanent(String)
    /// Not now (offline, a server error, a rate limit): the queue keeps it and tries again later.
    case retry
    /// The account has not agreed to the community rules (`terms-not-accepted`): the queue keeps the write, asks for the
    /// agreement and sends again once it is given, not on a back-off.
    case needsTerms
    /// The instance no longer takes this app's version: the queue holds everything, with no timer.
    case needsUpdate
    /// The key no longer works: the queue keeps it until this iPhone is signed in again.
    case signedOut
}
