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
