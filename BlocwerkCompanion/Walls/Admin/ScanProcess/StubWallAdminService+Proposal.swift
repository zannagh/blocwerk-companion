import Foundation

/// A proposed 3D model without a server: a main surface over a kickboard, one unsure side piece and an edge where the scan
/// stops. Confirming makes the scan's update ready; Scan again fails the scan.
extension StubWallAdminService {
    func proposedModel(_ wallId: UUID, scanId: UUID) async throws -> ScanModelProposal {
        func facet(_ id: String, _ name: String, _ angle: Double, _ box: [Double], reason: String? = nil) -> ScanProposalFacet {
            let (x0, z0, x1, z1) = (box[0], box[1], box[2], box[3])
            return ScanProposalFacet(
                id: id, name: name, angleDeg: angle, widthMm: x1 - x0, heightMm: z1 - z0,
                frontMm: [[x0, z0], [x1, z0], [x1, z1], [x0, z1]], reason: reason, areaM2: reason == nil ? nil : 1.8)
        }
        return ScanModelProposal(
            scanId: scanId, jobId: UUID(), modelId: UUID(), widthMm: 3_100, heightMm: 3_000, angleDeg: 30,
            facets: [facet("main", "Main surface", 30, [0, 400, 3_100, 3_000]), facet("kick", "Kickboard", 0, [0, 0, 3_100, 400])],
            unsure: [facet("side", "not joined to the wall", 10, [3_100, 400, 4_000, 2_400], reason: "not joined to the wall")],
            edges: [ScanProposalEdge(facet: "main", fromMm: [0, 3_000], toMm: [3_100, 3_000], kind: "coverageEnd", sure: false, neighbour: nil)],
            warnings: ["The main wall's top was hardly filmed."])
    }

    func confirmProposal(_ wallId: UUID, scanId: UUID, _ confirmation: ScanModelConfirmation) async throws {
        try await setStatus(wallId, scanId, .imported)
    }

    func discardProposal(_ wallId: UUID, scanId: UUID) async throws {
        try await setStatus(wallId, scanId, .failed)
    }

    private func setStatus(_ wallId: UUID, _ scanId: UUID, _ status: ScanState) async throws {
        var settings = try await scanSettings(wallId)
        guard let index = settings.scans.firstIndex(where: { $0.scanId == scanId && $0.status == .modelProposed }) else {
            throw WallAdminError.conflict("This scan has no proposed 3D model waiting for confirmation.")
        }
        settings.scans[index].status = status
        scanLists[wallId] = settings
    }
}
