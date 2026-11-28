import Foundation

/// An invite waiting for the member's yes: whose instance it is for, and whether it was opened before signing in.
struct PendingInvite: Equatable, Sendable {
    let token: String
    /// Set when the link names another instance the app knows: joining first switches to it.
    var switchTo: URL?
    var openedBeforeSignIn = false
}
