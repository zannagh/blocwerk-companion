import Foundation

/// The "Process this scan" panel (`GET /api/v1/walls/{w}/scans/{s}/process`): the package's photos with their panels,
/// whether the wall can take a scan update now, and why not.
struct ScanProcessInfo: Codable, Equatable, Sendable {
    let scanId: UUID
    let photos: [ScanPanelPhoto]
    let hasActiveModel: Bool
    let openUpdate: Bool
    /// Why processing cannot start now, or nil.
    let blocked: String?
    let jobId: UUID?
    /// Whether a scan computer can take the scan now; nil on an older instance and while the scan's own job runs.
    var runner: ScanRunnerNotice? = nil
}

extension ScanProcessInfo {
    private enum CodingKeys: String, CodingKey {
        case scanId, photos, hasActiveModel, openUpdate, blocked, jobId, runner
    }

    /// The runner notice is advice: one that cannot be read does not fail the panel.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        scanId = try container.decode(UUID.self, forKey: .scanId)
        photos = try container.decode([ScanPanelPhoto].self, forKey: .photos)
        hasActiveModel = try container.decode(Bool.self, forKey: .hasActiveModel)
        openUpdate = try container.decode(Bool.self, forKey: .openUpdate)
        blocked = try container.decodeIfPresent(String.self, forKey: .blocked)
        jobId = try container.decodeIfPresent(UUID.self, forKey: .jobId)
        runner = try? container.decodeIfPresent(ScanRunnerNotice.self, forKey: .runner)
    }
}
