import Foundation

/// The 3D view for a visitor of a public wall: the web's own page, without a session or any credential. `frame=app` leaves
/// out the site's bar and the ways to its other pages.
struct PublicView3DService: View3DService {
    /// Also when the wall stopped being public since its page was opened, which looks the same.
    static let noAnswer = View3DError.refused(
        "The 3D view could not be opened. Check the connection. If that is not it, the wall may not be public any more.")

    let visitor: PublicVisitorAPI

    /// An older instance has no answer, so it offers no 3D view.
    func status(_ wallId: UUID) async throws -> View3DStatus {
        guard wallId == visitor.wallId, let wall = await visitor.wall() else {
            throw Self.noAnswer
        }
        return wall.view3D
    }

    /// Asked once more before the page opens: the wall may not be public any more, and an older instance's page would come
    /// with the site around it.
    func session(_ wallId: UUID, boulderId: UUID?) async throws -> View3DSession {
        let status = try await status(wallId)
        guard status == .ok else {
            throw View3DError.unavailable(status)
        }
        let page = APIClient.url(for: "/walls/\(WallPaths.id(wallId))/3d", on: visitor.client.baseURL)
        let query = [URLQueryItem(name: "frame", value: "app")]
            + (boulderId.map { [URLQueryItem(name: "boulder", value: WallPaths.id($0))] } ?? [])
        return View3DSession(url: page.appending(queryItems: query), expiresAt: nil)
    }
}
