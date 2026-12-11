import Foundation

/// "Process this scan": the panel over the device route (`GET /api/v1/walls/{w}/scans/{s}/process`) and the start over the
/// scan routes (`POST /api/walls/{w}/scans/{s}/process`, where a linked device key is a writable personal key). An outsider
/// gets a 404 from the first and a 403 from the second; either is shown, never read as a role.
extension HTTPWallAdminService {
    func scanProcessInfo(_ wallId: UUID, scanId: UUID) async throws -> ScanProcessInfo {
        try await call("GET", wall(wallId, "scans/\(WallPaths.id(scanId))/process"))
    }

    @discardableResult
    func startProcessing(_ wallId: UUID, scanId: UUID, photos: [ScanPanelPhoto]?) async throws -> UUID? {
        let path = "/api/walls/\(WallPaths.id(wallId))/scans/\(WallPaths.id(scanId))/process"
        let body = try photos.map { try JSONEncoder().encode(ScanProcessRequest(photos: $0)) }
        let data = try await send("POST", path, body: body)
        return (try? DocumentDecoder.decode(ScanProcessStarted.self, from: data))?.jobId
    }
}
