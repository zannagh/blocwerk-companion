import Foundation

/// When to offer linking an Apple ID after a fresh sign-in: only where the instance says none is linked yet.
enum AppleLinkOffer {
    static func shouldOffer(_ profile: MeProfile) -> Bool {
        profile.appleLinked == false
    }

    static let title = "Link your Apple ID?"
    static let message = "Then Sign in with Apple signs this iPhone in to your Blocwerk account, for example after Face ID changed. You can also do this later in Profile."
}
