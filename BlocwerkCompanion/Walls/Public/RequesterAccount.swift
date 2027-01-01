import Foundation

/// What a wall's admins would see of the reader who asks to join it, as the server says it.
struct RequesterAccount: Decodable, Equatable, Sendable {
    let name: String
    let email: String?
    var emailConfirmed: Bool? = nil

    /// There is an address and the server says it is not confirmed; the admins read the same.
    var showsNotConfirmed: Bool {
        email != nil && emailConfirmed == false
    }
}
