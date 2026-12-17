import Foundation

/// The instance's `terms-not-accepted` refusal of a comment or a beta video, and the two events around it: the app
/// has to show the rules sheet, and the account has agreed so the held-back writes can go.
enum TermsRefusal {
    /// The `code` of the 403.
    static let code = "terms-not-accepted"

    /// Asks the app to show the rules sheet (`AuthStore.requireTerms`).
    static func announce() {
        NotificationCenter.default.post(name: .termsRequired, object: nil)
    }
}

extension Notification.Name {
    /// A queued write or an upload was refused until the account agrees to the community rules.
    static let termsRequired = Notification.Name("termsRequired")
    /// The account agreed to the community rules; queues send what they kept.
    static let termsAgreed = Notification.Name("termsAgreed")
}
