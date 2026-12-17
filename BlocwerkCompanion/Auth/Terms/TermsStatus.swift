import Foundation

/// Whether an account agreed to the instance's community rules, as `GET /api/v1/me/account` says.
enum TermsStatus: Equatable, Sendable {
    /// The instance does not say (an older one without `termsAcceptedAt`): nothing is asked and nothing is held back.
    case unknown
    /// `termsAcceptedAt` is null: the account has not agreed.
    case pending
    /// The account agreed; the instance's timestamp, kept as sent.
    case agreed(String)
}
