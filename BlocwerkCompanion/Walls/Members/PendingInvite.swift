import Foundation

/// An invite waiting for the member's yes: whose instance it is for, and whether it was opened before signing in.
struct PendingInvite: Equatable, Sendable {
    /// How long an opened invite waits for the yes (across a sign-in, say) before it is forgotten.
    static let lifetime: TimeInterval = 24 * 60 * 60

    let token: String
    /// Set when the link names another instance the app knows: joining first switches to it.
    var switchTo: URL?
    var openedBeforeSignIn = false
    /// The instance the invite arrived for: the one in use, or the one it switches to. Joining happens only there.
    var origin: URL?
    var receivedAt = Date()

    func isExpired(at now: Date) -> Bool {
        now.timeIntervalSince(receivedAt) > Self.lifetime
    }

    /// The same invite after the switch: it is asked about again, now for the instance that is in use.
    func afterSwitch() -> PendingInvite {
        PendingInvite(token: token, switchTo: nil, openedBeforeSignIn: openedBeforeSignIn, origin: origin, receivedAt: receivedAt)
    }
}
