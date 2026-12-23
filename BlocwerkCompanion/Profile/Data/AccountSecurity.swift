import Foundation

/// The account's sign-in set-up from `GET /api/v1/me/security`, read-only. No secret is part of it.
struct AccountSecurity: Decodable, Equatable, Sendable {
    var email: String?
    var emailVerified: Bool
    var hasPassword: Bool
    var loginUsername: String?
    var totpEnabled: Bool
    /// How many recovery codes still work; nil from an instance older than 1.8.0, which has none.
    var recoveryCodesLeft: Int? = nil
    var linkedProviders: [String]
    /// The page of the instance where all of this is changed, for example `/profile?tab=account`.
    var manageUrl: String

    /// How many recovery codes are left, once two-factor is on and the instance has them.
    var codesLeft: Int? {
        totpEnabled ? recoveryCodesLeft : nil
    }

    /// With three codes or fewer it is time for new ones, which are made on the web only.
    var codesWarning: String? {
        switch codesLeft {
        case 0: "You have no recovery codes. Make ten on the web, so a lost phone doesn't lock you out."
        case 1: "1 recovery code is left. It works only in the browser, where it switches two-factor off as well. Make new ones on the web, so a lost phone doesn't lock you out."
        case let left? where left <= 3: "\(left) recovery codes are left. Make new ones on the web, so a lost phone doesn't lock you out."
        default: nil
        }
    }
}
