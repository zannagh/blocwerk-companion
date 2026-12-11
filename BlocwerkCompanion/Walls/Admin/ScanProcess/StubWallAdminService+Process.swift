import Foundation

/// "Process this scan" without a server: two photos of the package, and a start that queues the scan.
extension StubWallAdminService {
    func scanProcessInfo(_ wallId: UUID, scanId: UUID) async throws -> ScanProcessInfo {
        guard try await scanSettings(wallId).scans.contains(where: { $0.scanId == scanId }) else {
            throw WallAdminError.refused("That scan is not a received scan of this wall.")
        }
        return ScanProcessInfo(
            scanId: scanId,
            photos: [ScanPanelPhoto(file: "panel-0.jpg", col: 0, row: 0), ScanPanelPhoto(file: "panel-1.jpg", col: nil, row: nil)],
            hasActiveModel: true, openUpdate: false, blocked: nil, jobId: nil)
    }

    @discardableResult
    func startProcessing(_ wallId: UUID, scanId: UUID, photos: [ScanPanelPhoto]?) async throws -> UUID? {
        var settings = try await scanSettings(wallId)
        guard let index = settings.scans.firstIndex(where: { $0.scanId == scanId }),
              settings.scans[index].processTitle != nil
        else {
            throw WallAdminError.refused("This scan cannot be processed now.")
        }
        settings.scans[index].status = .queued
        scanLists[wallId] = settings
        return UUID()
    }
}
