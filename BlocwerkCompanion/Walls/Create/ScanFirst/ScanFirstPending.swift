import Foundation

/// A wall made with "Create Wall and scan" whose scan upload has not started yet: kept on this device, so leaving the
/// page does not lose which wall the scan is for. `recordingSince` is when the recorder was last opened for it: a
/// finished scan started since then is this wall's.
struct ScanFirstPending: Codable, Equatable, Sendable {
    let wallId: UUID
    let wallName: String
    /// The instance and account the wall was made by; nobody else sees it.
    let owner: ScanFirstOwner
    var recordingSince: Date?
}
