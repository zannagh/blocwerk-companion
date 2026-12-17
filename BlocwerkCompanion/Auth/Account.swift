import Foundation

/// `GET /api/v1/me/account`: who the key belongs to.
struct Account: Decodable, Equatable, Sendable {
    let id: UUID
    let displayName: String
    let email: String?
    /// Relative, for example `/api/v1/me/avatar`; nil when the account has no picture.
    let avatarUrl: String?
    let keyName: String
    /// Whether the account agreed to the community rules (`termsAcceptedAt`); decoded in `Account+Terms`.
    var terms: TermsStatus = .unknown
    /// Whether the instance offers this account the TopLogger import; nil from an instance that does not say.
    var topLoggerImport: Bool? = nil

    /// The TopLogger tab shows unless the instance says the import is off for this account.
    var offersTopLoggerImport: Bool {
        topLoggerImport ?? true
    }
}
