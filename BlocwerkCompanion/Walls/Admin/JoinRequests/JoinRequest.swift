import Foundation

/// Somebody who asked to join a public wall, as its admins see them (`GET …/access-requests/pending`): the address only
/// where the person was told before sending, and never their account's id.
struct JoinRequest: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    /// The name is what they typed for this request, not their account's.
    let nameIsTheirOwnChoice: Bool
    let accountAgeDays: Int
    let note: String?
    let createdAt: Date
    var email: String? = nil
    var emailConfirmed: Bool? = nil

    /// "account 12 days old", in the website's words.
    var accountAge: String {
        Self.accountAge(days: accountAgeDays)
    }

    static func accountAge(days: Int) -> String {
        let age = switch days {
        case ...0: "made today"
        case 1: "1 day old"
        case ..<60: "\(days) days old"
        default: "\(days / 30) months old"
        }
        return "account \(age)"
    }
}
