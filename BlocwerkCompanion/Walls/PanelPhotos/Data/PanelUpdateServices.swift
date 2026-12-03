import Foundation

/// The panel update for a source: HTTP for an instance, the stub over the fixtures.
enum PanelUpdateServices {
    static func service(for source: any WallDataSource, cells: [PanelCell]) -> any PanelUpdateService {
        if let http = source as? HTTPWallDataSource {
            return HTTPPanelUpdateService(client: http.client)
        }
        return StubPanelUpdateService(cells: cells)
    }
}
