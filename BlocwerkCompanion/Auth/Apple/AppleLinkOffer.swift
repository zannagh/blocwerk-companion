import Foundation

/// When to offer linking an Apple ID after a fresh sign-in: only where the instance says none is linked yet.
enum AppleLinkOffer {
    static func shouldOffer(_ profile: MeProfile) -> Bool {
        profile.appleLinked == false
    }

    /// Whether the offer still holds the screen: the question, the linking (Apple's own sign-in UI) and the outcome alert.
    /// The rules sheet waits for all three.
    static func isOpen(asking: Bool, linking: Bool, outcome: String?) -> Bool {
        asking || linking || outcome != nil
    }

    static let title = "Link your Apple ID?"
    static let message = "Then Sign in with Apple signs this device in to your Blocwerk account, for example after Face ID or Touch ID changed. You can also do this later in Profile."
}
