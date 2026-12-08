import Foundation

/// A visitor link to open: its token, the link's origin, and the known instance it belongs to. When this device holds
/// a key for that instance (active or not), the reads carry it and the instance answers for the account: a member goes
/// to the wall, anybody else is told the link is for guests. A guest's one-time link is never claimed by a member.
struct VisitLink: Identifiable, Equatable, Sendable {
    let token: String
    let origin: URL
    let instance: URL

    var id: String {
        token
    }
}
