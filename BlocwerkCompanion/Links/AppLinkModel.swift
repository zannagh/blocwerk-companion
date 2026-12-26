import Foundation
import Observation

/// Links of an instance opened in the app (universal links): a wall, a gym or a boulder opens on the Walls tab when this
/// device is signed in to that instance (signed out, a gym's pages open there as a visitor's), a visitor link opens its
/// landing, and anything else (share links, web-only pages, a wall of an instance the app is not signed in to, a gym of
/// another instance) shows as the web page.
@MainActor
@Observable
final class AppLinkModel {
    /// The wall to open on the Walls tab.
    var wallRequest: WallRequest?
    /// Other pages to open there.
    var pages: [WallRoute]?
    /// A gym to show somebody who is signed out.
    var gymVisit: PublicGymVisit?
    var visit: VisitLink?
    var webPage: LinkedPage?

    /// Handles `url` when it is one of these links on a known instance; false for anything else (an invite, another
    /// scheme, an unknown host).
    @discardableResult
    func receive(_ url: URL, active: URL?, known: [URL], signedIn: Bool) -> Bool {
        // Only an instance the app knows, as with invites: a link to anywhere else is not opened.
        let origin = AppLink.origin(of: url)
        guard let link = AppLink.parse(url), ([active].compactMap(\.self) + known).contains(where: { AppLink.origin(of: $0) == origin }) else {
            return false
        }
        let isActive = active.flatMap(AppLink.origin(of:)) == AppLink.origin(of: url)
        switch link {
        case .visit(let token, let origin):
            let instance = ([active].compactMap(\.self) + known).first { AppLink.origin(of: $0) == origin } ?? origin
            visit = VisitLink(token: token, origin: origin, instance: instance)
        case .wall(let wallId, let boulderId, _) where isActive && signedIn:
            wallRequest = WallRequest(wallId: wallId, boulderId: boulderId)
        case .pages(let pages, _) where isActive && signedIn:
            self.pages = pages
        case .pages(let pages, _) where isActive:
            if let gym = PublicGymVisit(pages: pages) {
                gymVisit = gym
            } else {
                webPage = LinkedPage(url: url)
            }
        case .wall, .pages:
            webPage = LinkedPage(url: url)
        case .web(let page):
            webPage = LinkedPage(url: page)
        }
        return true
    }
}
