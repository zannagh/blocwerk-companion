import SwiftUI

/// One 3D service per source, and what each wall answered, so swiping the carousel does not ask again.
@MainActor
enum View3DServices {
    private static var shelf = ServiceShelf<any View3DService>()
    private static var statuses: [String: View3DStatus] = [:]

    static func service(for source: any WallDataSource) -> any View3DService {
        shelf.service(for: source) {
            if let visited = source as? PublicWallDataSource {
                PublicView3DService(visitor: visited.makeVisitor())
            } else if let http = source.instanceSource {
                HTTPView3DService(client: http.client)
            } else {
                StubView3DService()
            }
        }
    }

    /// The wall's status, asked once per app run; nil when it could not be asked (offline, an older instance).
    static func status(of wallId: UUID, in source: any WallDataSource) async -> View3DStatus? {
        let key = "\(source.serviceIdentity)|\(wallId)"
        if let known = statuses[key] {
            return known
        }
        guard let status = try? await service(for: source).status(wallId) else {
            return nil
        }
        statuses = statuses.filter { !ServiceShelf<View3DStatus>.isStale($0.key, for: source) }
        statuses[key] = status
        return status
    }
}
