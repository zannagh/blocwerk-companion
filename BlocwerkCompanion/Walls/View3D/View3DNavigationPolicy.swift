import Foundation

/// What the 3D web view may load as a page: the viewer URL itself, and pages of the same wall on the viewer's own
/// origin over HTTPS (the 3D page reloading with another boulder or mode). Everything else (other walls, sign-in,
/// another site, a link out) is refused, so the web view is never more than the 3D view of this wall.
struct View3DNavigationPolicy: Equatable {
    let viewer: URL
    let wallId: UUID

    func allows(_ url: URL) -> Bool {
        if url == viewer {
            return true
        }
        guard url.scheme == "https", viewer.scheme == "https",
              url.host() == viewer.host(), url.port == viewer.port
        else {
            return false
        }
        let wallPath = "/walls/\(WallPaths.id(wallId))/"
        return url.path().lowercased().hasPrefix(wallPath) && url.path().lowercased().contains("/3d")
    }
}
