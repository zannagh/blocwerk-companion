import Foundation

/// What the 3D web view may load as a page: the viewer URL itself, and the 3D page of the same wall on the viewer's own
/// origin over HTTPS (reloading with another boulder or mode). Everything else (other walls, sign-in,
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
        // "/walls/{w}/3d", or "/walls/{w}/shared/{token}/3d".
        let parts = url.path().lowercased().split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 4 || (parts.count == 6 && parts[3] == "shared" && ![".", ".."].contains(parts[4])) else {
            return false
        }
        return parts[0].isEmpty && parts[1] == "walls" && parts[2] == WallPaths.id(wallId) && parts.last == "3d"
    }
}
