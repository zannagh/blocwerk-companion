import Foundation

/// A visitor link to open: its token, the instance it is for, and whether this device is signed in there (then the
/// instance answers for the account: a member goes to the wall, anybody else is told the link is for guests).
struct VisitLink: Identifiable, Equatable, Sendable {
    let token: String
    let origin: URL
    let signedIn: Bool

    var id: String {
        token
    }
}
