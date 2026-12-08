import Foundation

/// What the wall admin pages read and change. Every call answers or throws `WallAdminError`; none is queued, since
/// each needs the server's answer (a role it refuses, a scan already applied).
protocol WallAdminService: Sendable {
    func settings(_ wallId: UUID) async throws -> WallSettings
    func change(_ wallId: UUID, _ change: WallSettingsChange) async throws -> WallSettings
    /// Replaces the single wall photo; answers its new sha.
    /// `requestId` makes a retry of the same upload count once.
    func uploadPhoto(_ wallId: UUID, data: Data, contentType: String, requestId: UUID) async throws -> String

    /// The member list and the current invite link come from `WallMembersService` (`GET …/members`,
    /// `POST …/invite-link`); these are the admin's changes to them.
    func setRole(_ wallId: UUID, userId: UUID, role: WallRole) async throws
    func removeMember(_ wallId: UUID, userId: UUID) async throws
    /// A new invite link; the old one stops working.
    func rotateInvite(_ wallId: UUID) async throws -> WallShareLink

    func scanSettings(_ wallId: UUID) async throws -> WallScanSettings
    func setScanMode(_ wallId: UUID, _ mode: WallScanMode) async throws -> WallScanSettings
    func deleteScan(_ wallId: UUID, scanId: UUID) async throws

    func deleteWall(_ wallId: UUID, confirmingName name: String) async throws
    /// Leaves the wall; the reader's beta videos on it are deleted unless `keepBetaVideos`.
    func leaveWall(_ wallId: UUID, keepBetaVideos: Bool) async throws

    /// Approves the kiosk tablet that shows `code` for this wall; the tablet then sets itself up.
    func approveKioskPairing(_ wallId: UUID, code: String) async throws
}

/// An admin service without the kiosk route says so.
extension WallAdminService {
    func approveKioskPairing(_ wallId: UUID, code: String) async throws { throw WallAdminError.notAvailable }
}
