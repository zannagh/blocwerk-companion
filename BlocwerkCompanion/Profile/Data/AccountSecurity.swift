import Foundation

/// The account's sign-in set-up from `GET /api/v1/me/security`, read-only. No secret is part of it.
struct AccountSecurity: Decodable, Equatable, Sendable {
    var email: String?
    var emailVerified: Bool
    var hasPassword: Bool
    var loginUsername: String?
    var totpEnabled: Bool
    var linkedProviders: [String]
    /// The page of the instance where all of this is changed, for example `/profile?tab=account`.
    var manageUrl: String
}
