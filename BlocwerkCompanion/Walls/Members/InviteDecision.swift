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
        if active.map({ names($0, host) }) == true {
            return .join
        }
        if let match = known.first(where: { names($0, host) }) {
            return .switchTo(match)
        }
        return .refuse(host: host)
    }

    /// The instance is the one the link names: https, the same host and the same port.
    private static func names(_ instance: URL, _ authority: String) -> Bool {
        instance.scheme == "https" && AppLink.authority(of: instance) == authority
    }
}
