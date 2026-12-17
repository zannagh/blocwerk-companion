import Foundation

/// The instance's `terms-not-accepted` refusal of a comment or a beta video, and the two events around it: the app
/// has to show the rules sheet, and the account has agreed so the held-back writes can go.
enum TermsRefusal {
    /// The `code` of the 403.
    static let code = "terms-not-accepted"

    /// Asks the app to show the rules sheet (`AuthStore.requireTerms`). `owner` is the account that wrote the refused
    /// write and `partition` its instance; the app acts only when both are the ones signed in now (nil: not known).
    /// An upload has no owner of its own (it goes with the key of the instance), so `anyOwner` is set for it.
    static func announce(owner: UUID?, partition: String?, anyOwner: Bool = false) {
        var info: [String: Any] = [anyOwnerKey: anyOwner]
        info[ownerKey] = owner
        info[partitionKey] = partition
        NotificationCenter.default.post(name: .termsRequired, object: nil, userInfo: info)
    }

    static let ownerKey = "owner"
    static let anyOwnerKey = "anyOwner"
    static let partitionKey = "partition"
}

extension Notification.Name {
    /// A queued write or an upload was refused until the account agrees to the community rules.
    static let termsRequired = Notification.Name("termsRequired")
    /// The account agreed to the community rules; queues send what they kept.
    static let termsAgreed = Notification.Name("termsAgreed")
}
