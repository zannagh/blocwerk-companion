import Foundation
import Observation

/// Links of an instance opened in the app (universal links): a wall or boulder opens on the Walls tab when this device
/// is signed in to that instance; anything else (visitor and share links, web-only pages, a wall of an instance the
/// app is not signed in to) shows as the web page.
@MainActor
@Observable
final class AppLinkModel {
    /// The wall to open on the Walls tab.
    var wallRequest: WallRequest?
    var webPage: LinkedPage?

    /// Handles `url` when it is one of these links; false for anything else (an invite, another scheme).
    @discardableResult
    func receive(_ url: URL, active: URL?, signedIn: Bool) -> Bool {
        guard let link = AppLink.parse(url) else {
            return false
        }
        let isActive = active.flatMap(AppLink.origin(of:)) == AppLink.origin(of: url)
        switch link {
        case .wall(let wallId, let boulderId, _) where isActive && signedIn:
            wallRequest = WallRequest(wallId: wallId, boulderId: boulderId)
        case .visit, .wall:
            webPage = LinkedPage(url: url)
        case .web(let page):
            webPage = LinkedPage(url: page)
        }
        return true
    }
}
