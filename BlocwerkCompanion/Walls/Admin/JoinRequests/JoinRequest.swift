import Foundation

/// Somebody who asked to join a public wall, as its admins see them (`GET …/access-requests/pending`): never their
/// e-mail and never their account's id.
struct JoinRequest: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    /// The name is what they typed for this request, not their account's.
    let nameIsTheirOwnChoice: Bool
    let accountAgeDays: Int
    let note: String?
    let createdAt: Date

    /// "account 12 days old", in the website's words.
    var accountAge: String {
        let age = switch accountAgeDays {
        case ...0: "made today"
        case 1: "1 day old"
        case ..<60: "\(accountAgeDays) days old"
        default: "\(accountAgeDays / 30) months old"
        }
        return "account \(age)"
    }
}
