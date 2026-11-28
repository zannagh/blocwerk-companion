import Foundation

/// What to do with an invite link given the instances the app knows. A web link is only ever used on the instance
/// it names: the same token on another instance (an anonymised copy of production, say) must not be joined there.
enum InviteDecision: Equatable {
    case join
    case switchTo(URL)
    case refuse(host: String)

    static func decide(for link: InviteLink, active: URL?, known: [URL]) -> InviteDecision {
        guard let host = link.host else {
            return .join
        }
        if active?.host()?.lowercased() == host {
            return .join
        }
        if let match = known.first(where: { $0.host()?.lowercased() == host }) {
            return .switchTo(match)
        }
        return .refuse(host: host)
    }
}
