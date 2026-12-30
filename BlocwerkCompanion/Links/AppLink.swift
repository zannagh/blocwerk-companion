import Foundation

/// A web link of an instance the app opens itself (the instance's `apple-app-site-association` lists `/join/*`,
/// `/visit/*`, `/walls/*` and the gym pages the app has a screen for; from a server before that list, a gym's pages come
/// from a tapped notification only). Joining by invite is `InviteLinkParser`'s; these are the rest.
enum AppLink: Equatable {
    /// A one-time visitor link: `/visit/{token}`.
    case visit(token: String, origin: URL)
    /// A wall, or one of its boulders: `/walls/{w}` and `/walls/{w}/boulders/{b}` (and their sub-pages).
    case wall(wallId: UUID, boulderId: UUID?, origin: URL)
    /// Pages of the app over one another, the last one in front: a wall with its update's review or its reports,
    /// `/walls/{w}/update` and `/walls/{w}/reports`, or a gym, `/gyms/{g}`, with the section or boulder the link names,
    /// or an invitation to help run one, `/gyms/invitation#{token}`.
    case pages([WallRoute], origin: URL)
    /// A page the app shows as the web does: share links and the web-only pages of walls and gyms.
    case web(URL)

    static func parse(_ url: URL) -> AppLink? {
        guard url.scheme == "https", url.user() == nil, url.password() == nil, let host = url.host(), !host.isEmpty, let origin = origin(of: url) else {
            return nil
        }
        let parts = url.pathComponents.filter { $0 != "/" }
        if parts.count == 2, parts[0] == "visit", isToken(parts[1]) {
            return .visit(token: parts[1], origin: origin)
        }
        if parts == ["gyms", "invitation"], let token = url.fragment(), isToken(token) {
            return .pages([.gymInvitation(token: token)], origin: origin)
        }
        if parts.count >= 2, parts[0] == "gyms" {
            return gymPages(parts, of: url).map { .pages($0, origin: origin) } ?? .web(url)
        }
        guard parts.first == "walls", parts.count >= 2, let wallId = UUID(uuidString: parts[1]) else {
            return nil
        }
        // A share link stays a web page here: it is the guest's view of that wall, not the reader's.
        if parts.contains("shared") {
            return .web(url)
        }
        if parts.count == 2 || (parts.count == 3 && parts[2] == "3d") {
            return .wall(wallId: wallId, boulderId: nil, origin: origin)
        }
        if parts.count == 4, parts[2] == "boulders", let boulderId = UUID(uuidString: parts[3]) {
            return .wall(wallId: wallId, boulderId: boulderId, origin: origin)
        }
        if parts.count == 3, let page = adminPage(parts[2], of: wallId) {
            return .pages([.wall(wallId), page], origin: origin)
        }
        return .web(url)
    }

    /// The gym, then its section or boulder; nil for the gym pages only the web has.
    private static func gymPages(_ parts: [String], of url: URL) -> [WallRoute]? {
        guard let gymId = UUID(uuidString: parts[1]) else {
            return nil
        }
        if parts.count == 2 {
            return [.gym(gymId)]
        }
        if parts.count == 3, parts[2] == "plan" {
            return [.gym(gymId), .gymPlan(gymId)]
        }
        guard parts.count == 4, let id = UUID(uuidString: parts[3]) else {
            return nil
        }
        switch parts[2] {
        case "sections":
            let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let isArchive = query.contains { $0.name.lowercased() == "archive" && $0.value?.lowercased() == "true" }
            return [.gym(gymId), .gymSection(gymId: gymId, sectionId: id, isArchive: isArchive)]
        case "boulders":
            return [.gym(gymId), .sectionBoulder(gymId: gymId, sectionId: nil, boulderId: id)]
        default:
            return nil
        }
    }

    /// The pages of a wall its admins are notified about.
    private static func adminPage(_ name: String, of wallId: UUID) -> WallRoute? {
        switch name {
        case "update": .wallUpdate(wallId)
        case "reports": .wallReports(wallId)
        default: nil
        }
    }

    /// `https://host[:port]`, the instance the link is for.
    static func origin(of url: URL) -> URL? {
        var components = URLComponents()
        components.scheme = url.scheme
        components.host = url.host()?.lowercased()
        components.port = url.port
        return components.url
    }

    /// `host[:port]` in lower case: what an invite link names, compared with an instance's own as a whole (a link for
    /// another port is another instance).
    static func authority(of url: URL) -> String? {
        guard let host = url.host()?.lowercased(), !host.isEmpty else {
            return nil
        }
        return url.port.map { "\(host):\($0)" } ?? host
    }

    /// ASCII letters, digits, `-` and `_` (a visitor token is 256 random bits, base64url).
    private static func isToken(_ text: String) -> Bool {
        text.count >= 16 && text.count <= 200
            && text.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }
    }
}
